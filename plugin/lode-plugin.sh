#!/bin/sh
# LoDE's minimise plugin: builds it for the running Hyprland when needed, then loads it.
#   lode-plugin.sh          load it (at login)
#   lode-plugin.sh on       turn it on again, also after it was turned off by a crash
#   lode-plugin.sh off      unload it
# If Hyprland crashed while the plugin was loaded, it stays off and you get a notification.
here=$(cd "$(dirname "$0")" && pwd)
state="${XDG_STATE_HOME:-$HOME/.local/state}/lode"
mkdir -p "$state"
so="$state/lode-minimize.so"
status() { echo "$1" > "$state/minimize-plugin"; }
note() {
    gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications \
        --method org.freedesktop.Notifications.Notify LoDE 'uint32 0' dialog-warning "$1" "$2" '@as []' '@a{sv} {}' 'int32 12000' >/dev/null 2>&1
}

case "$1" in
    off) hyprctl plugin unload "$so" >/dev/null 2>&1; rm -f "$state/plugin-loaded"; status off; exit 0 ;;
    on)  rm -f "$state/plugin-off" ;;
esac

# right after login Hyprland can be too busy to answer, so ask a few times
minor=; tries=0
while [ -z "$minor" ] && [ $tries -lt 20 ]; do
    minor=$(hyprctl version 2>/dev/null | sed -n 's/^Hyprland 0\.\([0-9]*\).*/\1/p' | head -1)
    [ -n "$minor" ] || { tries=$((tries + 1)); sleep 1; }
done
[ -n "$minor" ] && [ "$minor" -ge 57 ] || { status too-old; exit 0; }
[ -f "$state/plugin-off" ] && { status off-after-crash; exit 0; }

# did Hyprland crash since the plugin was last loaded?
if [ -f "$state/plugin-loaded" ] &&
   [ -n "$(find "${XDG_CACHE_HOME:-$HOME/.cache}/hyprland" -name 'hyprlandCrashReport*' -newer "$state/plugin-loaded" 2>/dev/null | head -1)" ]; then
    touch "$state/plugin-off"; rm -f "$state/plugin-loaded"; status off-after-crash
    note "Minimise button plugin turned off" "Hyprland crashed while it was on, so LoDE turned it off to be safe. You can turn it on again in Settings, Personalize."
    exit 0
fi

# build it again when Hyprland changed
# (on LonaOS a ready-made one comes with LoDE; it is used as long as it was made for exactly this Hyprland)
ver="$(pacman -Q hyprland 2>/dev/null) $(hyprctl version 2>/dev/null | head -1) $(cksum < "$here/lode-minimize.cpp")"   # also rebuilt when LoDE updates the plugin
ready=/usr/lib/lode
if [ -f "$ready/lode-minimize.so" ] && [ "$(cat "$ready/built-for" 2>/dev/null)" = "$(pacman -Q hyprland 2>/dev/null) $(cksum < "$here/lode-minimize.cpp")" ]; then
    if [ "$(cat "$state/plugin-built-for" 2>/dev/null)" != "$ver" ]; then cp "$ready/lode-minimize.so" "$so.new" && mv "$so.new" "$so" && echo "$ver" > "$state/plugin-built-for"; fi
fi
if [ ! -f "$so" ] || [ "$(cat "$state/plugin-built-for" 2>/dev/null)" != "$ver" ]; then
    command -v g++ >/dev/null && pkg-config --exists hyprland || { status cant-build; exit 0; }
    status building
    if g++ -shared -fPIC -O2 -std=c++2c $(pkg-config --cflags hyprland pixman-1 libdrm) \
        "$here/lode-minimize.cpp" -o "$so.new" > "$state/plugin-build.log" 2>&1; then
        mv "$so.new" "$so"; echo "$ver" > "$state/plugin-built-for"
    else
        status build-failed; exit 0
    fi
fi

hyprctl plugin unload "$so" >/dev/null 2>&1
if hyprctl plugin load "$so" > "$state/plugin-load.log" 2>&1 && ! grep -qiE 'error|fail|could not|couldn' "$state/plugin-load.log"; then
    touch "$state/plugin-loaded"; status on
else
    status load-failed
fi
