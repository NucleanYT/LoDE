pragma Singleton
// Shared state: settings, app lookup and window actions.
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick

Singleton {
    id: root
    property bool startOpen: false
    readonly property bool onHyprland: (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? "") !== ""
    readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/lode"
    readonly property alias pinned: settings.pinned
    readonly property bool startCenter: settings.start === "center"
    readonly property var prefs: settings     // every setting, for the Settings app
    function save(): void { file.writeAdapter() }

    // "night", "ridge", "wind", or the full path of your own picture.
    readonly property var wallpapers: ["night", "ridge", "wind"]
    readonly property string wallpaperUrl: settings.wallpaper.startsWith("/") ? "file://" + settings.wallpaper : Theme.asset("wallpapers/" + (wallpapers.includes(settings.wallpaper) ? settings.wallpaper : "night") + ".jpg")
    function nextWallpaper(): void {
        settings.wallpaper = wallpapers[(wallpapers.indexOf(settings.wallpaper || "night") + 1) % wallpapers.length]
        file.writeAdapter()
    }

    FileView {
        id: file
        path: root.configDir + "/settings.json"
        watchChanges: true
        blockLoading: true
        printErrors: false
        onFileChanged: reload()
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
        }
    }

    function isPinned(id: string): bool { return settings.pinned.includes(id) }
    function togglePin(id: string): void {
        settings.pinned = isPinned(id) ? settings.pinned.filter(p => p !== id) : [...settings.pinned, id]
        file.writeAdapter()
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
        if (entry.runInTerminal) Quickshell.execDetached({ command: [settings.terminal || "xterm", "-e", ...entry.command], workingDirectory: entry.workingDirectory })
        else entry.execute()
    }

    // ---- windows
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
        Quickshell.execDetached(["sh", "-c", 'LODE_SETTINGS_PAGE="$1" exec qs -n -p "$2"', "lode", page ?? "", Quickshell.shellPath("Settings.qml")])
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
