#!/usr/bin/env bash
# Removes LoDE. Packages and your ~/.config/lode settings are left alone.
set -euo pipefail
[ "$(id -u)" -ne 0 ] || { echo "Run this as your normal user, not with sudo." >&2; exit 1; }
sudo rm -f /usr/local/bin/lode-session /usr/share/wayland-sessions/lode.desktop
rm -rf "${XDG_DATA_HOME:-$HOME/.local/share}/lode"
rm -f "${XDG_DATA_HOME:-$HOME/.local/share}/applications/lode-settings.desktop"
rm -rf "${XDG_DATA_HOME:-$HOME/.local/share}/icons/Lona" "${XDG_DATA_HOME:-$HOME/.local/share}/icons/Lona-dark"   # themes you got from gnome-look stay
rm -rf "${XDG_STATE_HOME:-$HOME/.local/state}/lode"
# your other desktop would still ask for the Lona pointer: back to the normal one
def="${XDG_DATA_HOME:-$HOME/.local/share}/icons/default/index.theme"
if [ -f "$def" ] && grep -q "Picked in LoDE Settings" "$def" && grep -q "^Inherits=Lona$" "$def"; then rm -f "$def"; fi
if [ "$(gsettings get org.gnome.desktop.interface cursor-theme 2>/dev/null)" = "'Lona'" ]; then
    gsettings reset org.gnome.desktop.interface cursor-theme; gsettings reset org.gnome.desktop.interface cursor-size
fi
case "$(gsettings get org.gnome.desktop.interface icon-theme 2>/dev/null)" in "'Lona"*) gsettings reset org.gnome.desktop.interface icon-theme ;; esac
for f in "${XDG_CONFIG_HOME:-$HOME/.config}"/gtk-3.0/settings.ini "${XDG_CONFIG_HOME:-$HOME/.config}"/gtk-4.0/settings.ini; do
    if [ -f "$f" ]; then sed -i '/^gtk-cursor-theme-name=Lona$/d; /^gtk-icon-theme-name=Lona/d' "$f"; fi
done
echo "LoDE is removed. Your settings are still in ~/.config/lode."
