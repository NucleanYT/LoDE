#!/usr/bin/env bash
# Gives a user their first LoDE settings in ~/.config/lode. Whatever is there already is kept.
# install.sh runs it, and so does lode-session for a user who logs in to LoDE for the first time.
set -euo pipefail
CONF="${XDG_CONFIG_HOME:-$HOME/.config}/lode"
mkdir -p "$CONF"
# the computer's layout; a new system has none yet, and localectl then says "(unset)"
kb=$(localectl status 2>/dev/null | sed -n 's/.*X11 Layout: *\([a-z,]*\) *$/\1/p' || true); kb=${kb:-us}
case ",$kb," in *,us,*|*,gb,*) ;; *) kb="us,$kb" ;; esac
if [ ! -f "$CONF/settings.json" ]; then
    pins=()
    find_app() { for id in "$@"; do for d in /usr/share/applications "$HOME/.local/share/applications" /var/lib/flatpak/exports/share/applications; do
        if [ -f "$d/$id.desktop" ]; then pins+=("\"$id\""); return; fi; done; done; }
    find_app lona-installer        # only there on the LonaOS USB stick
    find_app org.gnome.Nautilus org.kde.dolphin thunar nemo pcmanfm
    find_app firefox google-chrome chromium brave-browser zen librewolf
    find_app kitty com.mitchellh.ghostty foot Alacritty org.kde.konsole org.gnome.Terminal
    term=""; for t in kitty ghostty foot alacritty konsole gnome-terminal; do if command -v "$t" >/dev/null; then term=$t; break; fi; done
    list=$(IFS=,; echo "${pins[*]:-}")
    layouts=$(echo "$kb" | sed 's/[^,]*/"&"/g')
    printf '{\n    "pinned": [%s],\n    "wallpaper": "night",\n    "terminal": "%s",\n    "layouts": [%s]\n}\n' "$list" "$term" "$layouts" > "$CONF/settings.json"
    if [ ! -f "$CONF/system.lua" ]; then
        opt=""; case "$kb" in *,*) opt="grp:alt_shift_toggle" ;; esac
        printf -- '-- Written by LoDE Settings. Your own changes go in user.lua, which is loaded after this file.\nhl.config({ input = {\n    kb_layout = "%s", kb_options = "%s",\n} })\n' "$kb" "$opt" > "$CONF/system.lua"
    fi
    echo "Keyboard layout: $kb"
    echo "Pinned: ${list:-nothing yet}"
else echo "Keeping your settings.json"; fi
if [ ! -f "$CONF/user.lua" ]; then
    cat > "$CONF/user.lua" <<EOF
-- Your own LoDE changes. This file is loaded last and is never overwritten.
-- Keyboard, mouse, wallpaper and Start are easier to change in the Settings app.

-- Examples (remove the two dashes to use one):
-- lode.files = "dolphin"
-- lode.terminal = "kitty"
-- hl.monitor({ output = "eDP-1", mode = "preferred", position = "auto", scale = 1.5 })
-- hl.config({ decoration = { blur = { enabled = false } } })   -- faster on weak graphics
EOF
else echo "Keeping your user.lua"; fi
