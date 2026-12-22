import Quickshell
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: pg
    spacing: 14
    readonly property var p: Desk.prefs
    readonly property var all: DesktopEntries.applications.values.filter(a => !a.noDisplay).sort((a, b) => a.name.localeCompare(b.name))
    function app(id: string): var { return all.find(a => a.id === id) ?? null }

    // which apps open which kinds of files: { "app.desktop": "text/plain;image/png;..." }
    property var mimes: ({})
    property var current: ({})
    readonly property var kinds: [
        // name, file type used to find apps, all types it is set for, how it is set
        ["Web browser", "x-scheme-handler/https", [], "browser"],
        ["Files", "inode/directory", ["inode/directory"], "files"],
        ["Text editor", "text/plain", ["text/plain"], ""],
        ["Pictures", "image/png", ["image/png", "image/jpeg", "image/webp", "image/gif", "image/bmp"], ""],
        ["Video", "video/mp4", ["video/mp4", "video/x-matroska", "video/webm", "video/quicktime", "video/x-msvideo"], ""],
        ["Music", "audio/mpeg", ["audio/mpeg", "audio/flac", "audio/ogg", "audio/x-wav", "audio/mp4"], ""],
        ["PDF documents", "application/pdf", ["application/pdf"], ""]
    ]
    function load(): void {
        SetHub.sh(`for d in /usr/share/applications ~/.local/share/applications /var/lib/flatpak/exports/share/applications ~/.local/share/flatpak/exports/share/applications; do
            for f in "$d"/*.desktop; do [ -f "$f" ] && printf '%s|%s\\n' "$(basename "$f")" "$(grep -m1 '^MimeType=' "$f" | cut -d= -f2)"; done; done`,
            out => { const m = {}; for (const l of out.split("\n")) { const i = l.indexOf("|"); if (i > 0) m[l.slice(0, i).replace(/\.desktop$/, "")] = l.slice(i + 1) } pg.mimes = m })
        SetHub.sh(`echo "x-scheme-handler/https=$(xdg-settings get default-web-browser 2>/dev/null)"; for t in inode/directory text/plain image/png video/mp4 audio/mpeg application/pdf; do echo "$t=$(xdg-mime query default $t 2>/dev/null)"; done`,
            out => { const c = {}; for (const l of out.split("\n")) { const i = l.indexOf("="); if (i > 0) c[l.slice(0, i)] = l.slice(i + 1).trim().replace(/\.desktop$/, "") } pg.current = c })
    }
    Component.onCompleted: load()
    function choose(kind: var, id: string): void {
        const file = id + ".desktop"
        if (kind[3] === "browser") SetHub.sh("xdg-settings set default-web-browser " + SetHub.quote(file), () => pg.load())
        else SetHub.sh("xdg-mime default " + SetHub.quote(file) + " " + kind[2].join(" "), () => pg.load())
        if (kind[3] === "files") { p.filesApp = id; SetHub.applySystem() }
    }
    readonly property var terminals: all.filter(a => a.categories.includes("TerminalEmulator"))

    SetTitle { text: "Apps" }
    SetGroup {
        heading: "Start when you log in"
        Repeater {
            model: pg.p.autostart
            SetRow {
                required property string modelData
                readonly property var entry: pg.app(modelData)
                icon: entry?.icon ?? "application-x-executable"
                text: entry?.name ?? modelData
                hint: entry ? "" : "Not installed"
                SetButton { text: "Remove"; onClicked: { pg.p.autostart = pg.p.autostart.filter(x => x !== modelData); Desk.save() } }
            }
        }
        SetPick {
            text: pg.p.autostart.length ? "Add another app" : "Add an app"
            hint: pg.p.autostart.length ? "" : "Apps here open by themselves after you log in"
            none: "Choose…"
            options: pg.all.filter(a => !pg.p.autostart.includes(a.id)).map(a => [a.id, a.name])
            value: ""
            searchable: true
            onPicked: v => { pg.p.autostart = [...pg.p.autostart, v]; Desk.save() }
        }
    }
    SetGroup {
        heading: "Default apps"
        Repeater {
            model: pg.kinds
            SetPick {
                required property var modelData
                text: modelData[0]
                readonly property var can: pg.all.filter(a => (pg.mimes[a.id] ?? "").split(";").includes(modelData[1]) || (modelData[3] === "browser" && a.categories.includes("WebBrowser")))
                options: can.map(a => [a.id, a.name])
                value: (modelData[3] === "files" && pg.p.filesApp) ? pg.p.filesApp : (pg.current[modelData[1]] ?? "")
                none: can.length ? "Not set" : "No app installed"
                enabled: can.length > 0
                searchable: false
                onPicked: v => pg.choose(modelData, v)
            }
        }
        SetPick {
            text: "Terminal"
            hint: "Opens with Win + Enter"
            readonly property string cmd: pg.p.terminal || ""
            options: pg.terminals.map(a => [a.command[0] ?? a.id, a.name])
            value: cmd
            none: pg.terminals.length ? "Automatic" : "No terminal installed"
            searchable: false
            onPicked: v => { pg.p.terminal = v; SetHub.applySystem() }
        }
    }
}
