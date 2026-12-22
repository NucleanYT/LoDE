#!/usr/bin/env bash
# Installs LoDE next to your current desktop. Nothing you already use is replaced.
set -euo pipefail
cd "$(dirname "$0")"
say() { printf '\n\033[1m%s\033[0m\n' "$*"; }
die() { printf '\nLoDE: %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -ne 0 ] || die "run this as your normal user, not with sudo. It asks for your password when needed."
command -v pacman >/dev/null || die "this installer is for Arch-based systems such as EndeavourOS."

PKGS=(hyprland quickshell qt6-wayland qt6-svg inter-font git grim slurp wl-clipboard hypridle hyprsunset xdg-utils pacman-contrib gcc
      brightnessctl playerctl pipewire wireplumber hyprpolkitagent xdg-desktop-portal-hyprland xdg-desktop-portal-gtk)

# a file manager and a terminal, only if there are none yet
has() { for c in "$@"; do command -v "$c" >/dev/null && return 0; done; return 1; }
has nautilus dolphin thunar nemo pcmanfm || PKGS+=(nautilus)
has kitty ghostty foot alacritty konsole gnome-terminal || PKGS+=(foot)

say "1/4  Installing packages (already installed ones are skipped)"
sudo pacman -S --needed "${PKGS[@]}" || die "pacman could not install everything. Update first with: sudo pacman -Syu   then run this again."

ver=$(Hyprland --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1 || true)
[ -n "$ver" ] || die "could not read the Hyprland version."
[ "$(printf '%s\n' 0.55 "$ver" | sort -V | head -1)" = 0.55 ] || die "LoDE needs Hyprland 0.55 or newer and you have $ver. Run: sudo pacman -Syu"
echo "Hyprland $ver is fine."

# Nothing of LoDE is copied until Hyprland accepts its config.
if ! Hyprland --verify-config -c "$PWD/hypr/lode.lua" 2>&1 | grep -q "config ok"; then
    echo "Errors occurred, not installed"
    exit 1
fi

say "2/4  Copying LoDE to ~/.local/share/lode"
DEST="${XDG_DATA_HOME:-$HOME/.local/share}/lode"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}/lode"
mkdir -p "$DEST" "$CONF"
rm -rf "$DEST/shell" "$DEST/hypr" "$DEST/tools"
cp -r shell hypr plugin tools "$DEST/"
# LoDE's own icons and mouse pointer, Lona
ICONS="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
mkdir -p "$ICONS"
newicons=; [ -d "$ICONS/Lona/apps" ] || newicons=1
rm -rf "$ICONS/Lona" "$ICONS/Lona-dark"; cp -a icons/Lona icons/Lona-dark "$ICONS/"
# Colloid (grey) for apps with a logo of their own, like browsers and games (from its maker's GitHub; skipped if you have it already)
if [ ! -f "$ICONS/Colloid-Grey/index.theme" ]; then
    echo "Getting the Colloid icons…"
    tmp=$(mktemp -d)
    if git clone -q --depth 1 https://github.com/vinceliuice/Colloid-icon-theme "$tmp/colloid" && (cd "$tmp/colloid" && ./install.sh -t grey -d "$ICONS" >/dev/null); then
        echo "Colloid icons installed."
    else
        echo "Couldn't get the Colloid icons right now; apps with a logo of their own just show their own icon."
    fi
    rm -rf "$tmp"
fi
APPS="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
mkdir -p "$APPS"
sed "s|@SHELL@|$DEST/shell|" apps/lode-settings.desktop > "$APPS/lode-settings.desktop"

say "3/4  Your settings in ~/.config/lode"
kb=$(localectl status 2>/dev/null | sed -n 's/.*X11 Layout: *//p' || true); kb=${kb:-us}
case ",$kb," in *,us,*|*,gb,*) ;; *) kb="us,$kb" ;; esac
if [ ! -f "$CONF/settings.json" ]; then
    pins=()
    find_app() { for id in "$@"; do for d in /usr/share/applications "$HOME/.local/share/applications" /var/lib/flatpak/exports/share/applications; do
        if [ -f "$d/$id.desktop" ]; then pins+=("\"$id\""); return; fi; done; done; }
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
# LoDE's icons used to be Colloid: whoever still has that default gets Lona, once
if [ -n "$newicons" ] && grep -q '"iconTheme": *"Colloid-Grey"' "$CONF/settings.json"; then
    sed -i 's/"iconTheme": *"Colloid-Grey"/"iconTheme": "Lona"/' "$CONF/settings.json"
    if [ -f "$CONF/system.lua" ]; then sed -i 's/"QS_ICON_THEME", "Colloid-Grey"/"QS_ICON_THEME", "Lona"/' "$CONF/system.lua"; fi
    case "$(gsettings get org.gnome.desktop.interface icon-theme 2>/dev/null || true)" in *Colloid-Grey*) LODE_NO_RESTART=1 sh tools/lode-icons.sh apply Lona auto >/dev/null || true ;; esac
    echo "Icons: Lona, LoDE's own (Settings → Icons has the others)"
fi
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

say "4/4  Adding LoDE to the login screen"
sudo install -Dm755 bin/lode-session /usr/local/bin/lode-session
sudo install -Dm644 session/lode.desktop /usr/share/wayland-sessions/lode.desktop

say "Done. Log out, pick LoDE on the login screen, and log in."
echo "Tap the Windows key for Start. If the taskbar ever fails, Win+Shift+Q logs you out."
