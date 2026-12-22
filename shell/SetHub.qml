pragma Singleton
// Shared by the Settings pages: writes Hyprland's part of the settings to system.lua and runs small commands.
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick

Singleton {
    id: hub
    readonly property var p: Desk.prefs

    // ---------- small shell commands: sh("command", (output, exitCode) => ...)
    Component {
        id: job
        Process {
            id: pr
            property var done
            stdout: StdioCollector {
                onStreamFinished: {
                    const i = text.lastIndexOf("@@")
                    if (pr.done) pr.done(i >= 0 ? text.slice(0, i) : text, i >= 0 ? parseInt(text.slice(i + 2)) : 0)
                    pr.destroy()
                }
            }
        }
    }
    function sh(script: string, done: var): void {
        const j = job.createObject(hub, { command: ["sh", "-c", script + "\necho \"@@$?\""], done: done ?? null })
        j.running = true
    }
    // run a script in a terminal window, and keep it open at the end so the result can be read
    function inTerminal(script: string): void {
        Quickshell.execDetached(["sh", "-c", `for c in "$2" kitty foot alacritty ghostty konsole gnome-terminal xterm; do [ -n "$c" ] && command -v "$c" >/dev/null && break; done
            run="( $1
); echo; printf 'Press Enter to close. '; read x"
            case "$c" in gnome-terminal) exec gnome-terminal -- sh -c "$run" ;; *) exec "$c" -e sh -c "$run" ;; esac`, "lode", script, Desk.prefs.terminal ?? ""])
    }
    function quote(s: string): string { return "'" + String(s).replace(/'/g, "'\\''") + "'" }

    // ---------- keyboard layouts
    readonly property var layoutNames: ({
        us: "English (US)", gb: "English (UK)", gr: "Greek", de: "German", fr: "French", es: "Spanish", it: "Italian",
        pt: "Portuguese", br: "Portuguese (Brazil)", nl: "Dutch", se: "Swedish", no: "Norwegian", dk: "Danish", fi: "Finnish",
        pl: "Polish", cz: "Czech", hu: "Hungarian", ro: "Romanian", bg: "Bulgarian", rs: "Serbian", hr: "Croatian",
        ru: "Russian", ua: "Ukrainian", tr: "Turkish", ara: "Arabic", il: "Hebrew", in: "Hindi", jp: "Japanese", kr: "Korean", cn: "Chinese"
    })
    // the keyboard line the installer wrote into user.lua; user.lua loads last, so it would undo changes made here
    property string oldLine: ""
    property var oldLayouts: []
    FileView {
        id: userFile
        path: Desk.configDir + "/user.lua"
        blockLoading: true
        printErrors: false
        onLoaded: {
            const m = text().match(/^hl\.config\(\{ input = \{ kb_layout = "([a-z,]*)", kb_options = "[^"]*" \} \}\)$/m)
            hub.oldLine = m ? m[0] : ""
            hub.oldLayouts = m ? m[1].split(",").filter(x => x) : []
        }
    }
    readonly property var layouts: p.layouts.length ? p.layouts : oldLayouts.length ? oldLayouts : ["us"]

    // ---------- system.lua
    FileView { id: systemFile; path: Desk.configDir + "/system.lua"; printErrors: false; atomicWrites: true }
    Timer { id: applySoon; interval: 250; onTriggered: if (Desk.onHyprland) Hyprland.dispatch("lode.apply()") }
    function flushNow(): void { systemFile.waitForJob(); userFile.waitForJob() }
    function lua(v: var): string { return typeof v === "string" ? JSON.stringify(v) : String(v) }
    function applySystem(): void {
        if (!p.layouts.length) p.layouts = layouts
        Desk.save()
        const opt = p.layouts.length > 1 ? (p.layoutSwitch === "win_space" ? "grp:win_space_toggle" : "grp:alt_shift_toggle") : ""
        const L = [
            "-- Written by LoDE Settings. Your own changes go in user.lua, which is loaded after this file.",
            "hl.config({",
            `    general = { gaps_in = ${Math.round(p.gaps / 2)}, gaps_out = ${p.gaps}, snap = { window_gap = ${p.gaps}, monitor_gap = ${p.gaps} } },`,
            `    decoration = { rounding = ${p.rounding}, blur = { enabled = ${p.blur} }, shadow = { enabled = ${p.shadows} } },`,
            `    animations = { enabled = ${p.animations} },`,
            "    input = {",
            `        kb_layout = ${lua(p.layouts.join(","))}, kb_options = ${lua(opt)}, numlock_by_default = ${p.numLock},`,
            `        repeat_delay = ${p.repeatDelay}, repeat_rate = ${p.repeatRate},`,
            `        sensitivity = ${p.mouseSpeed.toFixed(2)}, accel_profile = ${lua(p.pointerAccel ? "adaptive" : "flat")}, left_handed = ${p.leftHanded},`,
            `        natural_scroll = ${p.naturalScroll}, follow_mouse = ${p.focusFollowsMouse ? 1 : 2},`,
            `        touchpad = { natural_scroll = ${p.touchpadNatural}, tap_to_click = ${p.tapToClick}, disable_while_typing = ${p.typingBlocksTouchpad} },`,
            "    },",
            "})"
        ]
        for (const [name, m] of Object.entries(p.monitors ?? {}))
            L.push(`hl.monitor({ output = ${lua(name)}, mode = ${lua(m.mode ?? "preferred")}, position = ${lua(m.x !== undefined ? m.x + "x" + m.y : "auto")}, scale = ${lua(m.scale ?? "auto")}${m.transform ? ", transform = " + m.transform : ""} })`)
        const files = p.filesApp ? DesktopEntries.applications.values.find(a => a.id === p.filesApp) : null
        if (files) L.push(`lode.files = ${lua(files.execString.replace(/\s*%[a-zA-Z]/g, ""))}`)
        if (p.terminal) L.push(`lode.terminal = ${lua(p.terminal)}`)
        L.push(`lode.set_tiling(${p.tiling})`)
        L.push(`lode.app_minimize = ${p.appMinimize}`)
        L.push(`lode.animate = ${p.animations}`)
        // the mouse pointer for apps started from now on (Settings also switches it at once with tools/lode-cursor.sh)
        if (p.iconTheme) L.push(`hl.env("QS_ICON_THEME", ${lua(p.iconTheme)})`)
        if (p.cursorTheme) for (const k of ["XCURSOR", "HYPRCURSOR"])
            L.push(`hl.env("${k}_THEME", ${lua(p.cursorTheme)})`, `hl.env("${k}_SIZE", "${p.cursorSize}")`)
        systemFile.setText(L.join("\n") + "\n")
        if (oldLine) {   // hand the keyboard over to Settings, keeping the old line as a comment
            userFile.setText(userFile.text().replace(oldLine, "-- The keyboard is now set in LoDE Settings:\n-- " + oldLine))
            oldLine = ""
        }
        applySoon.restart()
    }
}
