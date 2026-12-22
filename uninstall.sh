#!/usr/bin/env bash
# Removes LoDE. Packages and your ~/.config/lode settings are left alone.
set -euo pipefail
[ "$(id -u)" -ne 0 ] || { echo "Run this as your normal user, not with sudo." >&2; exit 1; }
sudo rm -f /usr/local/bin/lode-session /usr/share/wayland-sessions/lode.desktop
rm -rf "${XDG_DATA_HOME:-$HOME/.local/share}/lode"
rm -f "${XDG_DATA_HOME:-$HOME/.local/share}/applications/lode-settings.desktop"
rm -rf "${XDG_DATA_HOME:-$HOME/.local/share}/icons/Lona"   # pointers you got from gnome-look stay
echo "LoDE is removed. Your settings are still in ~/.config/lode."
