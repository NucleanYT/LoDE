#!/bin/sh
# The keyboard's own light, on laptops that have one (ASUS, ThinkPad, Dell, Framework, Chromebook…).
#   lode-keylight.sh status      prints "LEVEL MAX", or "none", or "missing" on an ASUS laptop whose light Linux doesn't see
#   lode-keylight.sh set LEVEL   0 is off
#   lode-keylight.sh up | down | toggle | cycle      (cycle goes off, low, medium, high, off on lights with few levels)
#   lode-keylight.sh first       at login: switches it on the very first time, if it is off. After that your own choice stays
#   lode-keylight.sh again       sends the level once more (some keyboards forget it while the computer sleeps)
LEDS="${LODE_LEDS:-/sys/class/leds}"
DMI="${LODE_DMI:-/sys/class/dmi/id}"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/lode"
dev=
for d in "$LEDS"/*kbd_backlight* "$LEDS"/*:kbd_backlight; do [ -r "$d/max_brightness" ] && { dev=$d; break; }; done
if [ -z "$dev" ]; then
    [ "${1:-}" = status ] || exit 1
    case "$(cat "$DMI/sys_vendor" 2>/dev/null)/$(cat "$DMI/chassis_type" 2>/dev/null)" in ASUS*/9|ASUS*/10|ASUS*/14|ASUS*/31|ASUS*/32) echo missing ;; *) echo none ;; esac
    exit 0
fi
max=$(cat "$dev/max_brightness"); now=$(cat "$dev/brightness" 2>/dev/null || echo 0)
step=$(( max > 10 ? max / 10 : 1 ))
put() {
    n=$1; [ "$n" -lt 0 ] && n=0; [ "$n" -gt "$max" ] && n=$max
    if [ -w "$dev/brightness" ]; then echo "$n" > "$dev/brightness"; else brightnessctl -q -d "$(basename "$dev")" set "$n"; fi
}
middle=$(( (max * 2 + 2) / 3 ))
case "${1:-status}" in
    status) echo "$now $max" ;;
    set)    put "${2:?level}" ;;
    up)     put $((now + step)) ;;
    down)   put $((now - step)) ;;
    cycle)  # what the single light key on ASUS laptops does on Windows too: off, low, medium, high, off
            if [ "$max" -le 3 ]; then [ "$now" -ge "$max" ] && put 0 || put $((now + 1)); else sh "$0" toggle; fi ;;
    toggle) if [ "$now" -gt 0 ]; then mkdir -p "$STATE"; echo "$now" > "$STATE/keylight"; put 0
            else last=$(cat "$STATE/keylight" 2>/dev/null); put "${last:-$middle}"; fi ;;
    first)  if [ ! -e "$STATE/keylight" ]; then
                mkdir -p "$STATE"; [ "$now" -gt 0 ] && echo "$now" > "$STATE/keylight" || { put "$middle" && echo "$middle" > "$STATE/keylight"; }
            fi ;;
    again)  put "$now" ;;
    *)      sed -n '2,8p' "$0"; exit 1 ;;
esac
