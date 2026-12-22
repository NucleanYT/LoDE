#!/bin/sh
# LoDE icon themes, used by Settings → Icons.
#   lode-icons.sh list                 every icon theme on this computer, one per line
#   lode-icons.sh install URL [NAME]   download a theme (a gnome-look file), unpack it and copy every icon theme
#                                      inside into ~/.local/share/icons; prints "installed: <theme>" per theme
#   lode-icons.sh apply THEME [dark|light|auto]   use it now: for the taskbar and Start (which restart for it) and for apps;
#                                      with "dark", apps get the theme's dark version if it has one; "auto" follows the apps' dark mode
set -u
ICONS="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
HERE=$(cd "$(dirname "$0")" && pwd)

# a folder is an icon theme when its index.theme lists icon folders (pointer themes don't)
is_theme() { [ -f "$1/index.theme" ] && grep -q '^Directories=' "$1/index.theme"; }
where() { for d in "$ICONS" "$HOME/.icons" /usr/local/share/icons /usr/share/icons; do [ -d "$d/$1" ] && { echo "$d/$1"; return 0; }; done; return 1; }

case "${1:-}" in
list)
    for d in "$ICONS" "$HOME/.icons" /usr/local/share/icons /usr/share/icons; do
        [ -d "$d" ] || continue
        for t in "$d"/*/; do t=${t%/}; is_theme "$t" && basename "$t"; done
    done | grep -vxE 'hicolor|locolor|default' | sort -u
    ;;

install)
    url=${2:?url}; label=${3:-theme}
    work=$(mktemp -d) || exit 1
    trap 'rm -rf "$work"' EXIT
    code=$(curl -sSL --retry 2 --retry-max-time 40 --connect-timeout 20 -m 900 -o "$work/file" -w '%{http_code}' "$url")
    case "$url" in file://*) [ -s "$work/file" ] && code=200 ;; esac
    case "$code" in
        200) [ -s "$work/file" ] || { echo "error: the download came back empty, try again"; exit 1; } ;;
        429) echo "error: gnome-look.org is busy right now, try again in a minute"; exit 1 ;;
        *) echo "error: the download did not work (${code:-no connection})"; exit 1 ;;
    esac
    mkdir "$work/x"
    unpack() { bsdtar -xf "$1" -C "$2" 2>/dev/null || tar -xf "$1" -C "$2" 2>/dev/null || { command -v unzip >/dev/null && unzip -qo "$1" -d "$2"; }; }
    unpack "$work/file" "$work/x" || { echo "error: the file is not an archive that LoDE can open"; exit 1; }
    find "$work/x" -type f \( -name '*.tar*' -o -name '*.tgz' -o -name '*.zip' -o -name '*.7z' \) > "$work/inner"
    while IFS= read -r a; do mkdir -p "$a.unpacked" && unpack "$a" "$a.unpacked"; done < "$work/inner"
    find "$work/x" -name index.theme | sort > "$work/found"
    mkdir -p "$ICONS"; n=0; done_names=" "
    while IFS= read -r f; do
        t=${f%/index.theme}
        is_theme "$t" || continue
        if [ "$t" = "$work/x" ]; then
            name=$(sed -n 's/^Name=//p' "$t/index.theme" | head -1); [ -n "$name" ] || name=$label
        else
            name=$(basename "$t")
        fi
        name=$(printf '%s' "$name" | tr -d '/' | tr -c 'A-Za-z0-9._+-' '-' | tr -s '-' | sed 's/^[-.]*//; s/-$//')
        [ -n "$name" ] || continue
        case "$done_names" in *" $name "*) continue ;; esac
        done_names="$done_names$name "
        rm -rf "${ICONS:?}/$name"
        cp -a "$t" "$ICONS/$name" || continue
        echo "installed: $name"; n=$((n + 1))
    done < "$work/found"
    [ "$n" -gt 0 ] || { echo "error: there is no Linux icon theme in this file"; exit 1; }
    # let GTK find new icons quickly
    for t in $done_names; do command -v gtk-update-icon-cache >/dev/null && gtk-update-icon-cache -qf "$ICONS/$t" 2>/dev/null; done
    ;;

apply)
    theme=${2:?theme}; mode=${3:-}
    where "$theme" >/dev/null || { echo "error: $theme is not installed"; exit 1; }
    # apps: the dark version of the theme in dark mode, when there is one
    app=$theme
    if [ "$mode" = auto ]; then case "$(gsettings get org.gnome.desktop.interface color-scheme 2>/dev/null)" in *dark*) mode=dark ;; esac; fi
    if [ "$mode" = dark ]; then for v in "$theme-dark" "$theme-Dark" "$theme-Night"; do where "$v" >/dev/null && { app=$v; break; }; done; fi
    gsettings set org.gnome.desktop.interface icon-theme "$app" 2>/dev/null
    for v in 3.0 4.0; do
        f="${XDG_CONFIG_HOME:-$HOME/.config}/gtk-$v/settings.ini"
        mkdir -p "${f%/*}"; [ -f "$f" ] || printf '[Settings]\n' > "$f"
        grep -q '^\[Settings\]' "$f" || printf '[Settings]\n' >> "$f"
        if grep -q '^gtk-icon-theme-name=' "$f"; then sed -i "s|^gtk-icon-theme-name=.*|gtk-icon-theme-name=$app|" "$f"; else sed -i "/^\[Settings\]/a gtk-icon-theme-name=$app" "$f"; fi
    done
    # the taskbar and Start read their icons once, so they restart (it takes a moment, nothing else closes)
    shell="$HERE/../shell"
    if [ -d "$shell" ] && [ -n "${WAYLAND_DISPLAY:-}" ] && [ "${LODE_NO_RESTART:-}" != 1 ]; then
        shell=$(cd "$shell" && pwd)
        qs kill -p "$shell" >/dev/null 2>&1
        sleep 0.4
        QS_ICON_THEME="$theme" setsid -f qs -p "$shell" >/dev/null 2>&1
    fi
    echo "applied: $theme (apps: $app)"
    ;;

*) sed -n '2,8p' "$0"; exit 1 ;;
esac
