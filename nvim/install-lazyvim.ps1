#Requires -RunAsAdministrator
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# --- Install Neovim + LazyVim on Windows ---

Write-Host "`n=== Installing prerequisites via winget ===" -ForegroundColor Cyan

$packages = @(
    @{ Id = 'Neovim.Neovim';              Name = 'Neovim' }
    @{ Id = 'Git.Git';                    Name = 'Git' }
    @{ Id = 'BurntSushi.ripgrep.MSVC';    Name = 'ripgrep' }
    @{ Id = 'sharkdp.fd';                 Name = 'fd' }
    @{ Id = 'JesseDuffield.lazygit';      Name = 'lazygit' }
    @{ Id = 'BrechtSanders.WinLibs.POSIX.UCRT'; Name = 'MinGW GCC (C compiler for treesitter)' }
)

foreach ($pkg in $packages) {
    Write-Host "  Installing $($pkg.Name)..." -ForegroundColor Yellow
    winget install --id $pkg.Id --accept-source-agreements --accept-package-agreements --silent
}

Write-Host "  MinGW GCC PATH is managed by winget." -ForegroundColor Green

Write-Host "`n=== Installing Nerd Font (0xProto) ===" -ForegroundColor Cyan
$fontZip = "$env:TEMP\0xProto.zip"
$fontDir = "$env:TEMP\0xProto"
Invoke-WebRequest -Uri 'https://github.com/ryanoasis/nerd-fonts/releases/latest/download/0xProto.zip' -OutFile $fontZip
if (Test-Path $fontDir) { Remove-Item $fontDir -Recurse -Force }
Expand-Archive $fontZip -DestinationPath $fontDir

$shellApp = New-Object -ComObject Shell.Application
$fontsFolder = $shellApp.Namespace(0x14)
$fontFile = Get-Item "$fontDir\0xProtoNerdFontMono-Regular.ttf"
$fontsFolder.CopyHere($fontFile.FullName, 0x10)
Remove-Item $fontZip -Force
Remove-Item $fontDir -Recurse -Force
Write-Host "  Installed 0xProto Nerd Font Mono (Regular). Set it as your terminal font." -ForegroundColor Green

Write-Host "`n=== Installing Python LSP dependencies ===" -ForegroundColor Cyan
try { & pip install python-lsp-server pynvim -ErrorAction Stop } catch {
    Write-Host "  pip warnings (non-fatal): $($_.Exception.Message)" -ForegroundColor Yellow
}

Write-Host "`n=== Backing up existing Neovim config ===" -ForegroundColor Cyan
$timestamp = Get-Date -Format 'yyyyMMddHHmmss'
$nvimPaths = @(
    "$env:LOCALAPPDATA\nvim"
    "$env:LOCALAPPDATA\nvim-data"
)
foreach ($p in $nvimPaths) {
    if (Test-Path $p) {
        $backup = "${p}.bak.${timestamp}"
        Write-Host "  Moving $p -> $backup"
        Rename-Item $p $backup
    }
}

Write-Host "`n=== Cloning LazyVim starter ===" -ForegroundColor Cyan
git clone https://github.com/LazyVim/starter "$env:LOCALAPPDATA\nvim"
Remove-Item "$env:LOCALAPPDATA\nvim\.git" -Recurse -Force

Write-Host "`n=== Applying custom configs ===" -ForegroundColor Cyan
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$keymapsSrc = Join-Path $scriptDir 'lazyvim\lua\config\keymaps.lua'
$keymapsDst = "$env:LOCALAPPDATA\nvim\lua\config\keymaps.lua"
Copy-Item $keymapsSrc $keymapsDst -Force
Write-Host "  Copied keymaps.lua"
$optionsSrc = Join-Path $scriptDir 'lazyvim\lua\config\options.lua'
$optionsDst = "$env:LOCALAPPDATA\nvim\lua\config\options.lua"
Copy-Item $optionsSrc $optionsDst -Force
Write-Host "  Copied options.lua"
$treesitterSrc = Join-Path $scriptDir 'lazyvim\lua\plugins\treesitter.lua'
$treesitterDst = "$env:LOCALAPPDATA\nvim\lua\plugins\treesitter.lua"
Copy-Item $treesitterSrc $treesitterDst -Force
Write-Host "  Copied treesitter.lua"

Write-Host "`n=== Done ===" -ForegroundColor Green
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "  1. Close and reopen your terminal so PATH updates take effect."
Write-Host "  2. Set 0xProto Nerd Font as your terminal font."
Write-Host "  3. Run 'nvim' - LazyVim will auto-install plugins on first launch."
Write-Host ""
