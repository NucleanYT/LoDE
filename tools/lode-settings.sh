#!/bin/sh
# Opens LoDE Settings, on a page if you name one (lode-settings.sh PageTime).
# If Settings is open already, it comes to the front and goes to that page.
shell=$(cd "$(dirname "$0")/../shell" && pwd)
qs -p "$shell/Settings.qml" ipc call settings open "${1:-}" >/dev/null 2>&1 && exit 0
LODE_SETTINGS_PAGE="${1:-}" exec qs -n -p "$shell/Settings.qml"
