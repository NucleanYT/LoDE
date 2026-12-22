#!/bin/sh
# LoDE mouse pointers, used by Settings → Mouse pointer.
#   lode-cursor.sh list                 every pointer theme on this computer, one per line
#   lode-cursor.sh install URL [NAME]   download a theme (a gnome-look file), unpack it and copy every
#                                       pointer theme inside into ~/.local/share/icons; prints "installed: <theme>" per theme
#   lode-cursor.sh apply THEME SIZE     use the theme now, in every app, and from the next login on
set -u
ICONS="${XDG_DATA_HOME:-$HOME/.local/share}/icons"

# a folder is a pointer theme when it has a cursors folder with the normal arrow in it
is_theme() { [ -e "$1/cursors/left_ptr" ] || [ -e "$1/cursors/default" ]; }

case "${1:-}" in
list)
    for d in "$ICONS" "$HOME/.icons" /usr/local/share/icons /usr/share/icons; do
        [ -d "$d" ] || continue
        for t in "$d"/*/; do t=${t%/}; is_theme "$t" && basename "$t"; done
    done | sort -u
    ;;

install)
    url=${2:?url}; label=${3:-theme}
    work=$(mktemp -d) || exit 1
    trap 'rm -rf "$work"' EXIT
    code=$(curl -sSL --retry 2 --retry-max-time 40 --connect-timeout 20 -m 600 -o "$work/file" -w '%{http_code}' "$url")
    case "$url" in file://*) [ -s "$work/file" ] && code=200 ;; esac     # a file on this computer
    case "$code" in
        200) [ -s "$work/file" ] || { echo "error: the download came back empty, try again"; exit 1; } ;;
        429) echo "error: gnome-look.org is busy right now, try again in a minute"; exit 1 ;;
        *) echo "error: the download did not work (${code:-no connection})"; exit 1 ;;
    esac
    mkdir "$work/x"
    unpack() { bsdtar -xf "$1" -C "$2" 2>/dev/null || tar -xf "$1" -C "$2" 2>/dev/null || { command -v unzip >/dev/null && unzip -qo "$1" -d "$2"; }; }
    unpack "$work/file" "$work/x" || { echo "error: the file is not an archive that LoDE can open"; exit 1; }
    # some downloads have archives inside the archive
    find "$work/x" -type f \( -name '*.tar*' -o -name '*.tgz' -o -name '*.zip' -o -name '*.7z' \) > "$work/inner"
    while IFS= read -r a; do mkdir -p "$a.unpacked" && unpack "$a" "$a.unpacked"; done < "$work/inner"
    find "$work/x" -type d -name cursors | sort > "$work/found"
    # build folders (dist, build, xcursors…) are often copies of the real theme next to them: skip those when there is a real one
    generic='^(dist|build|out|output|src|xcursors?|x11|themes?)([-_].*)?$'
    real=0
    while IFS= read -r c; do t=${c%/cursors}; is_theme "$t" && [ "$t" != "$work/x" ] && ! basename "$t" | grep -qiE "$generic" && real=1; done < "$work/found"
    mkdir -p "$ICONS"; n=0; done_names=" "
    while IFS= read -r c; do
        t=${c%/cursors}
        is_theme "$t" || continue
        g=0; basename "$t" | grep -qiE "$generic" && g=1
        [ $g = 1 ] && [ $real = 1 ] && continue
        # the theme's own name: its folder, or for a bare or build folder, the name in index.theme or of the download
        if [ "$t" = "$work/x" ] || [ $g = 1 ]; then
            name=$(sed -n 's/^Name=//p' "$t/index.theme" 2>/dev/null | head -1)
            [ -n "$name" ] || name=$label
        else
            name=$(basename "$t")
        fi
        name=$(printf '%s' "$name" | tr -d '/' | tr -c 'A-Za-z0-9._+-' '-' | tr -s '-' | sed 's/^[-.]*//')
        [ -n "$name" ] || continue
        case "$done_names" in *" $name "*) continue ;; esac
        done_names="$done_names$name "
        rm -rf "${ICONS:?}/$name"
        cp -a "$t" "$ICONS/$name" || continue
        [ -f "$ICONS/$name/index.theme" ] || printf '[Icon Theme]\nName=%s\n' "$name" > "$ICONS/$name/index.theme"
        echo "installed: $name"; n=$((n + 1))
    done < "$work/found"
    [ "$n" -gt 0 ] || { echo "error: there are no Linux mouse pointers in this file (it may be for Windows or macOS)"; exit 1; }
    ;;

apply)
    theme=${2:?theme}; size=${3:-24}
    # now, in Hyprland itself
    hyprctl setcursor "$theme" "$size" >/dev/null 2>&1
    # GTK and GNOME apps
    gsettings set org.gnome.desktop.interface cursor-theme "$theme" 2>/dev/null
    gsettings set org.gnome.desktop.interface cursor-size "$size" 2>/dev/null
    for v in 3.0 4.0; do
        f="${XDG_CONFIG_HOME:-$HOME/.config}/gtk-$v/settings.ini"
        mkdir -p "${f%/*}"; [ -f "$f" ] || printf '[Settings]\n' > "$f"
        grep -q '^\[Settings\]' "$f" || printf '[Settings]\n' >> "$f"
        for kv in "gtk-cursor-theme-name=$theme" "gtk-cursor-theme-size=$size"; do
            k=${kv%%=*}
            if grep -q "^$k=" "$f"; then sed -i "s|^$k=.*|$kv|" "$f"; else sed -i "/^\[Settings\]/a $kv" "$f"; fi
        done
    done
    # every other app (X11 apps, and the fallback for the rest)
    mkdir -p "$ICONS/default"
    printf '[Icon Theme]\nName=Default\nComment=Picked in LoDE Settings\nInherits=%s\n' "$theme" > "$ICONS/default/index.theme"
    echo "applied: $theme $size"
    ;;

*) sed -n '2,7p' "$0"; exit 1 ;;
esac
