pragma Singleton
// Shared state: settings, app lookup and window actions.
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick

Singleton {
    id: root
    property bool startOpen: false
    // the taskbar, Start, panels, notifications and Settings: their own switch, and until it is used they go along with the apps
    readonly property bool darkShell: (settings.darkShell || settings.darkApps) === "on"
    Binding { target: Theme; property: "dark"; value: root.darkShell }
    Binding { target: Theme; property: "motion"; value: settings.animations }
    // the screen that Start, quick settings and the calendar open on: the one whose taskbar was clicked, or the one in use
    property var panelScreen: null
    function screenInUse(): var { return Quickshell.screens.find(s => s.name === (Hyprland.focusedMonitor?.name ?? "")) ?? panelScreen }
    property bool quickOpen: false        // quick settings, next to the clock
    property bool calendarOpen: false     // the calendar, from the clock
    // one panel at a time
    onStartOpenChanged: if (startOpen) { quickOpen = false; calendarOpen = false }
    onQuickOpenChanged: if (quickOpen) { startOpen = false; calendarOpen = false }
    onCalendarOpenChanged: if (calendarOpen) { startOpen = false; quickOpen = false }
    readonly property bool onHyprland: (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? "") !== ""
    readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/lode"
    readonly property alias pinned: settings.pinned
    readonly property bool startCenter: settings.start === "center"
    readonly property var prefs: settings     // every setting, for the Settings app
    // ---- saving: every change saves itself shortly after; changes made close together are saved once
    signal saved
    property bool reading: false
    Timer { id: saveSoon; interval: 250; onTriggered: root.flush() }
    function save(): void { saveSoon.restart() }
    function flush(): void { saveSoon.stop(); file.writeAdapter() }
    function flushNow(): void { if (saveSoon.running) flush(); file.waitForJob() }

    // "night", "ridge", "wind", or the full path of your own picture.
    readonly property var wallpapers: ["night", "ridge", "wind", "aurora", "peaks", "tide", "forest", "orbit", "silk"]
    readonly property string wallpaperUrl: settings.wallpaper.startsWith("/") ? "file://" + settings.wallpaper.split("/").map(encodeURIComponent).join("/") : Theme.asset("wallpapers/" + (wallpapers.includes(settings.wallpaper) ? settings.wallpaper : "night") + ".jpg")
    function nextWallpaper(): void {
        settings.wallpaper = wallpapers[(wallpapers.indexOf(settings.wallpaper || "night") + 1) % wallpapers.length]
        save()
    }

    FileView {
        id: file
        path: root.configDir + "/settings.json"
        blockLoading: true
        printErrors: false
        onLoaded: root.reading = false
        onAdapterUpdated: if (!root.reading) root.save()
        onSaved: root.saved()
        JsonAdapter {
            id: settings
            property list<string> pinned: []
            property string wallpaper: ""
            property string terminal: ""
            property string start: ""       // "center" puts Start in the middle of the screen; normally it opens above the Start button
            property int startWidth: 0      // 0 means the normal size
            property int startHeight: 0
            // keyboard and mouse, written to system.lua for Hyprland by the Settings app
            property list<string> layouts: []
            property string layoutSwitch: "alt_shift"   // or "win_space"
            property real mouseSpeed: 0                 // -1 slow to 1 fast
            property bool naturalScroll: false
            property bool touchpadNatural: true
            property bool tapToClick: true
            property bool typingBlocksTouchpad: true
            property int repeatDelay: 600               // ms before a held key repeats
            property int repeatRate: 25                 // repeats per second
            property bool numLock: false
            property bool pointerAccel: true            // "enhance pointer precision"
            property bool leftHanded: false
            property bool focusFollowsMouse: false
            // windows
            property bool tiling: false                 // windows side by side instead of floating
            property bool appMinimize: true             // the plugin that makes the minimise button inside apps work
            property string cursorTheme: "Lona"         // mouse pointer theme; Lona is LoDE's own
            property int cursorSize: 24
            property string iconTheme: "Lona"            // app icons; Lona is LoDE's own
            property int rounding: 18
            property int gaps: 8
            property bool blur: true
            property bool shadows: true
            property bool animations: true
            // screens: { "DP-1": { mode, scale, x, y } }
            property var monitors: ({})
            property bool nightLight: false
            property int nightWarmth: 4500              // kelvin
            // taskbar
            property string clock: ""                   // "", "24" or "12"
            property bool clockSeconds: false
            property bool clockDate: true
            property string weekStart: ""               // the calendar: "", "monday" or "sunday"
            property bool appNames: true
            property bool batteryPercent: true
            // notifications
            property bool doNotDisturb: false
            property int notifySeconds: 5
            // power: minutes, 0 means never
            property int screenOff: 10
            property int sleepAfter: 0
            // apps
            property list<string> autostart: []
            property string filesApp: ""
            property string darkShell: ""               // "on" or "off"; empty: the same as darkApps
            property string darkApps: ""                // "on" or "off"; empty: leave the system as it is
        }
    }

    // Settings and the taskbar are two programs that share settings.json. When the file changes, compare it with what this
    // one has: the same means it was our own save; different means the other one saved, so read it again.
    FileView {
        id: peek
        path: file.path
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            if (saveSoon.running) return        // a change of our own is about to be saved
            let d
            try { d = JSON.parse(text()) } catch (e) { return }
            const flat = v => JSON.stringify(v && typeof v === "object" && v.length !== undefined ? [...v] : v)
            if (Object.keys(d).some(k => settings[k] !== undefined && flat(settings[k]) !== flat(d[k]))) { root.reading = true; file.reload() }
        }
    }

    // ---- dark mode for apps: the colour preference GTK 4, libadwaita, Firefox and Chrome follow, plus the GTK 3 theme
    // Turning it off keeps the theme's name, so turning it back on returns to the same dark theme.
    function darkScript(on: bool): string {
        return `k=org.gnome.desktop.interface
cur=$(gsettings get $k gtk-theme 2>/dev/null | tr -d "'")
has() { for d in "$HOME/.themes" "$HOME/.local/share/themes" /usr/share/themes; do [ -d "$d/$1/gtk-3.0" ] && return 0; done; [ "$1" = Adwaita-dark ]; }
if [ ${on ? 1 : 0} = 1 ]; then
    gsettings set $k color-scheme prefer-dark
    case "$cur" in *-dark|*-Dark) ;; *) for t in "$cur-dark" "$cur-Dark" Adwaita-dark; do has "$t" && { gsettings set $k gtk-theme "$t"; break; }; done ;; esac
    v=1
else
    gsettings set $k color-scheme default
    case "$cur" in *-dark) b=\${cur%-dark} ;; *-Dark) b=\${cur%-Dark} ;; *) b= ;; esac
    [ -n "$b" ] && { has "$b" || [ "$b" = Adwaita ]; } && gsettings set $k gtk-theme "$b"
    v=0
fi
for g in gtk-3.0 gtk-4.0; do
    f="\${XDG_CONFIG_HOME:-$HOME/.config}/$g/settings.ini"; mkdir -p "\${f%/*}"
    [ -f "$f" ] || printf '[Settings]\n' > "$f"
    if grep -q '^gtk-application-prefer-dark-theme' "$f"; then sed -i "s/^gtk-application-prefer-dark-theme.*/gtk-application-prefer-dark-theme=$v/" "$f"
    else sed -i "/^\\[Settings\\]/a gtk-application-prefer-dark-theme=$v" "$f"; fi
done
# the icon theme's dark or light version for apps (the taskbar keeps its icons, no restart)
[ -n ${SetHub.quote(settings.iconTheme)} ] && LODE_NO_RESTART=1 sh ${SetHub.quote(Quickshell.shellDir + "/../tools/lode-icons.sh")} apply ${SetHub.quote(settings.iconTheme)} ${on ? "dark" : "light"} >/dev/null 2>&1
gsettings get $k color-scheme`
    }

    // back to how LoDE is when it's new; pinned apps, keyboard layouts, terminal, wallpaper, screens and dark mode stay
    function resetPrefs(): void {
        settings.start = ""
        settings.startWidth = 0
        settings.startHeight = 0
        settings.mouseSpeed = 0
        settings.naturalScroll = false
        settings.touchpadNatural = true
        settings.tapToClick = true
        settings.typingBlocksTouchpad = true
        settings.repeatDelay = 600
        settings.repeatRate = 25
        settings.numLock = false
        settings.pointerAccel = true
        settings.leftHanded = false
        settings.focusFollowsMouse = false
        settings.tiling = false
        settings.appMinimize = true
        settings.cursorTheme = "Lona"
        settings.cursorSize = 24
        settings.iconTheme = "Lona"
        settings.rounding = 18
        settings.gaps = 8
        settings.blur = true
        settings.shadows = true
        settings.animations = true
        settings.nightLight = false
        settings.nightWarmth = 4500
        settings.clock = ""
        settings.clockSeconds = false
        settings.clockDate = true
        settings.weekStart = ""
        settings.appNames = true
        settings.batteryPercent = true
        settings.doNotDisturb = false
        settings.notifySeconds = 5
        settings.screenOff = 10
        settings.sleepAfter = 0
        settings.autostart = []
        settings.filesApp = ""
        save()
    }

    function isPinned(id: string): bool { return settings.pinned.includes(id) }
    function togglePin(id: string): void {
        settings.pinned = isPinned(id) ? settings.pinned.filter(p => p !== id) : [...settings.pinned, id]
        save()
    }

    // the app entry for a window, matched several ways, since apps name their windows differently (a window called "Notes" may belong to "notes-desktop")
    function entryFor(appId: string): var {
        if (!appId) return null
        const all = DesktopEntries.applications.values
        const a = appId.toLowerCase()
        const low = s => (s ?? "").toLowerCase()
        return DesktopEntries.byId(appId)
            ?? all.find(e => low(e.startupClass) === a)
            ?? all.find(e => low(e.id) === a || low(e.id).endsWith("." + a))
            ?? all.find(e => low(e.name) === a)
            ?? all.find(e => low(e.id).replace(/-(desktop|bin|app|electron)$/, "") === a.replace(/-(desktop|bin|app|electron)$/, ""))
            ?? all.find(e => low((e.command ?? [])[0]).split("/").pop() === a)
            ?? DesktopEntries.heuristicLookup(appId)
    }

    function launch(entry: var): void {
        if (!entry) return
        launched(entry.id)
        if (entry.runInTerminal) Quickshell.execDetached({ workingDirectory: entry.workingDirectory, command: ["sh", "-c",
            `for t in "$0" kitty foot alacritty ghostty konsole gnome-terminal xterm; do [ -n "$t" ] && command -v "$t" >/dev/null && break; done
             case "$t" in *gnome-terminal) exec "$t" -- "$@" ;; *) exec "$t" -e "$@" ;; esac`, settings.terminal, ...entry.command] })
        else entry.execute()
    }

    // ---- windows
    property var bars: []           // every screen's taskbar
    signal launched(string id)      // the taskbar icon hops until the app's window is there
    function hypr(top: var): var { return onHyprland && top ? top.HyprlandToplevel.handle : null }
    function isMinimized(top: var): bool { return top.minimized || (hypr(top)?.workspace?.name ?? "").startsWith("special:") }
    function minimize(top: var): void {
        const h = hypr(top)
        if (h) Hyprland.dispatch(`lode.minimize("0x${h.address}")`)
        else top.minimized = true
    }
    function show(top: var): void {
        const h = hypr(top)
        if (h) Hyprland.dispatch(`lode.restore("0x${h.address}")`)
        else { top.minimized = false; top.activate() }
    }
    function toggle(top: var): void { top.activated && !isMinimized(top) ? minimize(top) : show(top) }

    // Locking needs hyprlock with a config file, so the button only shows when that exists.
    property bool canLock: false
    Process {
        running: true
        command: ["sh", "-c", "command -v hyprlock >/dev/null && ls ~/.config/hypr/hyprlock.* >/dev/null 2>&1"]
        onExited: code => root.canLock = code === 0
    }

    function openSettings(page: string): void {
        Quickshell.execDetached(["sh", Quickshell.shellDir + "/../tools/lode-settings.sh", page ?? ""])
    }

    function power(what: string): void {
        const cmd = {
            lock: "hyprlock",
            logout: "command -v hyprshutdown >/dev/null && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'",
            restart: "systemctl reboot",
            shutdown: "systemctl poweroff"
        }[what]
        if (cmd) Quickshell.execDetached(["sh", "-c", cmd])
    }
}
