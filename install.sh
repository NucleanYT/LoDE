#!/usr/bin/env bash
# Installs LoDE next to your current desktop. Nothing you already use is replaced.
set -euo pipefail
cd "$(dirname "$0")"
say() { printf '\n\033[1m%s\033[0m\n' "$*"; }
die() { printf '\nLoDE: %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -ne 0 ] || die "run this as your normal user, not with sudo. It asks for your password when needed."
command -v pacman >/dev/null || die "this installer is for Arch-based systems such as EndeavourOS."

PKGS=(hyprland quickshell qt6-wayland qt6-svg inter-font git grim slurp wl-clipboard hypridle hyprsunset xdg-utils pacman-contrib fakeroot gcc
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
bash "$DEST/tools/lode-setup.sh"
# LoDE's icons used to be Colloid: whoever still has that default gets Lona, once
if [ -n "$newicons" ] && grep -q '"iconTheme": *"Colloid-Grey"' "$CONF/settings.json"; then
    sed -i 's/"iconTheme": *"Colloid-Grey"/"iconTheme": "Lona"/' "$CONF/settings.json"
    if [ -f "$CONF/system.lua" ]; then sed -i 's/"QS_ICON_THEME", "Colloid-Grey"/"QS_ICON_THEME", "Lona"/' "$CONF/system.lua"; fi
    case "$(gsettings get org.gnome.desktop.interface icon-theme 2>/dev/null || true)" in *Colloid-Grey*) LODE_NO_RESTART=1 sh tools/lode-icons.sh apply Lona auto >/dev/null || true ;; esac
    echo "Icons: Lona, LoDE's own (Settings → Icons has the others)"
fi

say "4/4  Adding LoDE to the login screen"
sudo install -Dm755 bin/lode-session /usr/local/bin/lode-session
sudo install -Dm644 session/lode.desktop /usr/share/wayland-sessions/lode.desktop

say "Done. Log out, pick LoDE on the login screen, and log in."
echo "Tap the Windows key for Start. If the taskbar ever fails, Win+Shift+Q logs you out."
