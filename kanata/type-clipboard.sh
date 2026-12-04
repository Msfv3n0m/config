#!/bin/bash
if [ "$XDG_SESSION_TYPE" = "wayland" ]; then
    wtype -- "$(wl-paste)"
else
    xdotool type -- "$(xclip -selection clipboard -o)"
fi
