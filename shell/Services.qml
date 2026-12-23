// Things LoDE runs in the background, following the settings: startup apps, night light, and turning the screen off when idle.
import Quickshell
import Quickshell.Io
import QtQuick

Scope {
    id: svc
    readonly property var p: Desk.prefs

    // ---------- startup apps, once per login (each login has its own Hyprland signature)
    Process {
        running: true
        command: ["sh", "-c", "m=\"${XDG_RUNTIME_DIR:-/tmp}/lode-started-$HYPRLAND_INSTANCE_SIGNATURE\"; [ -e \"$m\" ] && exit 1; touch \"$m\""]
        onExited: code => { if (code === 0) { startApps.start(); pointer.start(); Quickshell.execDetached(["sh", Quickshell.shellDir + "/../tools/lode-keylight.sh", "first"]) } }
    }
    Timer {
        id: startApps
        interval: 1500
        repeat: true
        property int tries: 0
        // the app list fills in shortly after login
        onTriggered: {
            if (!DesktopEntries.applications.values.length && ++tries < 10) return
            stop()
            for (const id of svc.p.autostart) Desk.launch(DesktopEntries.applications.values.find(a => a.id === id))
        }
    }

    // ---------- dark mode for apps, as chosen in Settings: once at the start, later changes are made by the switch itself
    function dark(): void { if (p.darkApps !== "") Quickshell.execDetached(["sh", "-c", Desk.darkScript(p.darkApps === "on")]) }

    // ---------- the mouse pointer for GTK apps and the rest, once per login (Hyprland's own comes from system.lua).
    // Only once: Settings switches it itself, and doing it again here when the settings file changes would undo that.
    Timer {
        id: pointer
        interval: 2000      // the settings file is read by then
        onTriggered: if (svc.p.cursorTheme) Quickshell.execDetached(["sh", Quickshell.shellDir + "/../tools/lode-cursor.sh", "apply", svc.p.cursorTheme, String(svc.p.cursorSize)])
    }

    // ---------- night light (hyprsunset)
    Process {
        id: sunset
        readonly property bool want: svc.p.nightLight
        command: ["hyprsunset", "-t", String(svc.p.nightWarmth)]
        onWantChanged: running = want
        onCommandChanged: if (running) { running = false; Qt.callLater(() => sunset.running = sunset.want) }
    }

    // ---------- screen off and sleep when idle (hypridle)
    readonly property string idleConf: {
        const on = "hyprctl dispatch 'lode.screen(true)'"
        const light = "sh '" + Quickshell.shellDir + "/../tools/lode-keylight.sh' again"      // some keyboards forget their light while asleep
        const parts = [`general {\n    after_sleep_cmd = ${on}; ${light}\n}`]
        if (p.screenOff > 0) parts.push(`listener {\n    timeout = ${p.screenOff * 60}\n    on-timeout = hyprctl dispatch 'lode.screen(false)'\n    on-resume = ${on}\n}`)
        if (p.sleepAfter > 0) parts.push(`listener {\n    timeout = ${p.sleepAfter * 60}\n    on-timeout = systemctl suspend\n}`)
        return "# Written by LoDE from your Settings.\n" + parts.join("\n\n") + "\n"
    }
    FileView { id: idleFile; path: Desk.configDir + "/hypridle.conf"; printErrors: false; atomicWrites: true }
    onIdleConfChanged: restartIdle.restart()
    Timer { id: restartIdle; interval: 400; onTriggered: { idleFile.setText(svc.idleConf); idleFile.waitForJob(); idle.running = false; Qt.callLater(() => idle.running = svc.p.screenOff > 0 || svc.p.sleepAfter > 0) } }
    Process {
        id: idle
        command: ["hypridle", "-c", Desk.configDir + "/hypridle.conf"]
        running: false
    }
    Component.onCompleted: { restartIdle.restart(); sunset.running = sunset.want; dark() }
}
