#!/usr/bin/env bash
set -euo pipefail

# --- Install Neovim + LazyVim on WSL/Ubuntu/Debian ---

echo "=== Installing dependencies ==="
sudo apt-get update
sudo apt-get install -y \
  git curl unzip build-essential \
  ripgrep fd-find \
  nodejs npm \
  python3 python3-pip python3-venv

# fd is installed as fdfind on Debian/Ubuntu; alias it
if command -v fdfind &>/dev/null && ! command -v fd &>/dev/null; then
  sudo ln -sf "$(command -v fdfind)" /usr/local/bin/fd
fi

echo "=== Installing Neovim (stable from GitHub releases) ==="
NVIM_VERSION="v0.11.2"
curl -fLo /tmp/nvim-linux-x86_64.tar.gz \
  "https://github.com/neovim/neovim/releases/download/${NVIM_VERSION}/nvim-linux-x86_64.tar.gz"
sudo rm -rf /opt/nvim
sudo tar -C /opt -xzf /tmp/nvim-linux-x86_64.tar.gz
sudo ln -sf /opt/nvim-linux-x86_64/bin/nvim /usr/local/bin/nvim
rm -f /tmp/nvim-linux-x86_64.tar.gz

echo "=== Installing lazygit ==="
LAZYGIT_VERSION=$(curl -fsSL https://api.github.com/repos/jesseduffield/lazygit/releases/latest | grep '"tag_name"' | sed -E 's/.*"v([^"]+)".*/\1/')
curl -fLo /tmp/lazygit.tar.gz \
  "https://github.com/jesseduffield/lazygit/releases/latest/download/lazygit_${LAZYGIT_VERSION}_Linux_x86_64.tar.gz"
sudo install /tmp/lazygit /usr/local/bin/ 2>/dev/null || {
  tar -xzf /tmp/lazygit.tar.gz -C /tmp lazygit
  sudo install /tmp/lazygit /usr/local/bin/
}
rm -f /tmp/lazygit.tar.gz /tmp/lazygit

echo "=== Backing up existing Neovim config ==="
for d in ~/.config/nvim ~/.local/share/nvim ~/.local/state/nvim ~/.cache/nvim; do
  [ -d "$d" ] && mv "$d" "${d}.bak.$(date +%s)"
done

echo "=== Cloning LazyVim starter ==="
git clone https://github.com/LazyVim/starter ~/.config/nvim
rm -rf ~/.config/nvim/.git

echo "=== Applying custom configs ==="
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cp -v "$SCRIPT_DIR/lazyvim/lua/config/keymaps.lua" ~/.config/nvim/lua/config/keymaps.lua

echo ""
echo "=== Done ==="
echo "Neovim $(nvim --version | head -1)"
echo ""
echo "Next steps:"
echo "  1. Install a Nerd Font on Windows (e.g. JetBrainsMono Nerd Font)"
echo "     and set it as your terminal font."
echo "  2. Run 'nvim' — LazyVim will auto-install plugins on first launch."
