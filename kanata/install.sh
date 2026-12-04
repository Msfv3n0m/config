#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

sudo mkdir -p /usr/bin/kanata
curl -fSL -o /tmp/kanata.zip https://github.com/jtroo/kanata/releases/download/v1.12.0/linux-binaries-x64.zip
unzip -o /tmp/kanata.zip -d /tmp/kanata-extract
sudo mv /tmp/kanata-extract/kanata_linux_x64 /usr/bin/kanata/
sudo cp "$SCRIPT_DIR/kanata.kbd" /usr/bin/kanata/
sudo sed -i 's|cmd pythonw C:\\Users\\JaredBieker\\Documents\\kanata\\type-clipboard.py|cmd /usr/bin/kanata/type-clipboard.sh|' /usr/bin/kanata/kanata.kbd
sudo cp "$SCRIPT_DIR/type-clipboard.sh" /usr/bin/kanata/
sudo chmod +x /usr/bin/kanata/type-clipboard.sh
sudo cp "$SCRIPT_DIR/kanata.service" /etc/systemd/system/kanata.service
rm -rf /tmp/kanata.zip /tmp/kanata-extract
sudo systemctl daemon-reload
sudo systemctl enable kanata
sudo systemctl start kanata
