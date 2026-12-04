import ctypes
import ctypes.wintypes

user32 = ctypes.windll.user32
kernel32 = ctypes.windll.kernel32

user32.GetClipboardData.restype = ctypes.c_void_p
user32.SendInput.argtypes = [ctypes.c_uint, ctypes.c_void_p, ctypes.c_int]
kernel32.GlobalLock.argtypes = [ctypes.c_void_p]
kernel32.GlobalLock.restype = ctypes.c_void_p
kernel32.GlobalUnlock.argtypes = [ctypes.c_void_p]

INPUT_KEYBOARD = 1
KEYEVENTF_UNICODE = 0x0004
KEYEVENTF_KEYUP = 0x0002


class KEYBDINPUT(ctypes.Structure):
    _fields_ = [
        ("wVk", ctypes.wintypes.WORD),
        ("wScan", ctypes.wintypes.WORD),
        ("dwFlags", ctypes.wintypes.DWORD),
        ("time", ctypes.wintypes.DWORD),
        ("dwExtraInfo", ctypes.c_size_t),
    ]


class MOUSEINPUT(ctypes.Structure):
    _fields_ = [
        ("dx", ctypes.wintypes.LONG),
        ("dy", ctypes.wintypes.LONG),
        ("mouseData", ctypes.wintypes.DWORD),
        ("dwFlags", ctypes.wintypes.DWORD),
        ("time", ctypes.wintypes.DWORD),
        ("dwExtraInfo", ctypes.c_size_t),
    ]


class INPUT(ctypes.Structure):
    class _INPUT(ctypes.Union):
        _fields_ = [("mi", MOUSEINPUT), ("ki", KEYBDINPUT)]

    _anonymous_ = ("_input",)
    _fields_ = [("type", ctypes.wintypes.DWORD), ("_input", _INPUT)]


def get_clipboard():
    user32.OpenClipboard(0)
    try:
        handle = user32.GetClipboardData(13)
        if not handle:
            return ""
        ptr = kernel32.GlobalLock(handle)
        if not ptr:
            return ""
        try:
            return ctypes.wstring_at(ptr)
        finally:
            kernel32.GlobalUnlock(handle)
    finally:
        user32.CloseClipboard()


VK_LMENU = 0xA4
VK_RMENU = 0xA5
VK_MENU = 0x12
VK_LCONTROL = 0xA2
VK_RCONTROL = 0xA3
VK_LSHIFT = 0xA0
VK_RSHIFT = 0xA1
VK_LWIN = 0x5B
VK_RWIN = 0x5C
VK_RETURN = 0x0D
VK_TAB = 0x09


def release_modifiers():
    modifiers = [VK_LMENU, VK_RMENU, VK_MENU, VK_LCONTROL, VK_RCONTROL,
                 VK_LSHIFT, VK_RSHIFT, VK_LWIN, VK_RWIN]
    events = []
    for vk in modifiers:
        if user32.GetAsyncKeyState(vk) & 0x8000:
            up = INPUT(type=INPUT_KEYBOARD)
            up.ki.wVk = vk
            up.ki.dwFlags = KEYEVENTF_KEYUP
            events.append(up)
    if events:
        arr = (INPUT * len(events))(*events)
        user32.SendInput(len(events), ctypes.byref(arr), ctypes.sizeof(INPUT))


VK_MAP = {'\n': VK_RETURN, '\r': VK_RETURN, '\t': VK_TAB}


def type_text(text):
    release_modifiers()
    text = text.replace('\r\n', '\n')
    events = []
    for char in text:
        vk = VK_MAP.get(char)
        if vk:
            down = INPUT(type=INPUT_KEYBOARD)
            down.ki.wVk = vk
            up = INPUT(type=INPUT_KEYBOARD)
            up.ki.wVk = vk
            up.ki.dwFlags = KEYEVENTF_KEYUP
        else:
            code = ord(char)
            down = INPUT(type=INPUT_KEYBOARD)
            down.ki.wScan = code
            down.ki.dwFlags = KEYEVENTF_UNICODE
            up = INPUT(type=INPUT_KEYBOARD)
            up.ki.wScan = code
            up.ki.dwFlags = KEYEVENTF_UNICODE | KEYEVENTF_KEYUP
        events.extend([down, up])
    if events:
        arr = (INPUT * len(events))(*events)
        user32.SendInput(len(events), ctypes.byref(arr), ctypes.sizeof(INPUT))


if __name__ == "__main__":
    text = get_clipboard()
    if text:
        type_text(text)
