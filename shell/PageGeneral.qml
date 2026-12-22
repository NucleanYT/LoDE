import Quickshell
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: pg
    spacing: 14
    readonly property var p: Desk.prefs
    property string host: ""
    property string lang: ""
    property var langs: []
    property string problem: ""
    property bool resetAsk: false
    property var hadLook: []

    function load(): void {
        SetHub.sh("cat /etc/hostname 2>/dev/null || uname -n", o => { pg.host = o.trim(); name.text = pg.host })
        SetHub.sh("localectl status 2>/dev/null | sed -n 's/.*LANG=\\([^ ]*\\).*/\\1/p' | head -1; echo '--'; localectl list-locales 2>/dev/null", o => {
            const [cur, list] = o.split("--")
            pg.lang = cur.trim()
            pg.langs = list.split("\n").map(x => x.trim()).filter(x => x && x !== "C.UTF-8")
        })
    }
    Component.onCompleted: load()
    function niceLang(code: string): string {
        const l = Qt.locale(code.split(".")[0])
        const n = l.nativeLanguageName ? l.nativeLanguageName.charAt(0).toUpperCase() + l.nativeLanguageName.slice(1) : code
        return n + (l.nativeTerritoryName ? " (" + l.nativeTerritoryName + ")" : "")
    }
    readonly property bool nameOk: /^[A-Za-z0-9][A-Za-z0-9-]{0,62}$/.test(name.text) && name.text !== host

    SetTitle { text: "General" }
    SetNote { visible: pg.problem !== ""; text: pg.problem; color: "#b3261e" }
    SetGroup {
        heading: "This computer"
        SetRow {
            text: "Computer name"
            hint: "How this PC shows up on your network and to Bluetooth devices. Letters, numbers and dashes."
            SetField { id: name; implicitWidth: 200; placeholder: "my-pc"; onAccepted: if (pg.nameOk) rename.clicked() }
            SetButton {
                id: rename
                text: "Rename"; strong: pg.nameOk; enabled: pg.nameOk
                onClicked: SetHub.sh("hostnamectl set-hostname " + SetHub.quote(name.text), (o, c) => { pg.problem = c ? "Renaming needs your password, and it wasn't given." : ""; pg.load() })
            }
        }
        SetPick {
            text: "Language"
            hint: "For menus in your apps. Changes after you log out and back in. Asks for your password."
            options: pg.langs.map(l => [l, pg.niceLang(l)])
            value: pg.lang
            none: pg.lang || "…"
            onPicked: v => SetHub.sh("localectl set-locale LANG=" + SetHub.quote(v), (o, c) => { pg.problem = c ? "Changing the language needs your password, and it wasn't given." : ""; pg.load() })
        }
        SetRow {
            visible: pg.langs.length <= 1
            text: "Missing a language?"
            hint: "Remove the # in front of it in /etc/locale.gen, then run  sudo locale-gen"
        }
    }

    SetGroup {
        heading: "Keyboard shortcuts"
        Repeater {
            model: [["Win", "Start"], ["Win + E", "Files"], ["Win + Enter", "Terminal"], ["Win + D", "Show the desktop"],
                ["Win + Left / Right", "Snap a window to half the screen, or swap tiled windows"], ["Win + A", "Quick settings"], ["Win + N", "Calendar"], ["Win + T", "Tiling on or off"], ["Win + V", "Float or tile this window"], ["Win + Up / Down", "Maximise, restore, minimise"],
                ["Alt + Tab", "Next window"], ["Alt + F4", "Close a window"], ["Win + drag", "Move a window from anywhere"],
                ["Win + W", "Next wallpaper"], ["Win + Shift + S", "Screenshot of an area"], ["Print Screen", "Screenshot of the screen"],
                ["Win + 1 to 9", "Workspaces"], ["Win + Shift + Q", "Log out"]]
            SetRow {
                id: key
                required property var modelData
                text: modelData[1]
                Rectangle {
                    implicitWidth: k.implicitWidth + 20; implicitHeight: 28; radius: 9; color: Theme.tone("#f0f0f3"); border { width: 1; color: Theme.tone("#dcdce1") }
                    Label { id: k; anchors.centerIn: parent; text: key.modelData[0]; font.pixelSize: 12; font.weight: Font.DemiBold }
                }
            }
        }
    }

    SetGroup {
        heading: "LoDE's settings"
        SetRow {
            text: "Settings folder"
            hint: "~/.config/lode. Your own Hyprland changes go in user.lua there."
            SetButton { text: "Open"; onClicked: Quickshell.execDetached(["xdg-open", Desk.configDir]) }
        }
        SetRow {
            text: "Reset LoDE's settings"
            hint: pg.resetAsk ? "Click again to reset. Your pinned apps, keyboard layouts, wallpaper, screens and dark mode stay." : "Back to how LoDE looks and works when it's new"
            SetButton { visible: pg.resetAsk; text: "Cancel"; onClicked: pg.resetAsk = false }
            SetButton {
                text: pg.resetAsk ? "Reset" : "Reset…"; strong: pg.resetAsk
                onClicked: {
                    if (!pg.resetAsk) { pg.resetAsk = true; return }
                    pg.resetAsk = false
                    pg.hadLook = [pg.p.cursorTheme, pg.p.cursorSize, pg.p.iconTheme]
                    Desk.resetPrefs()
                    resetDone.start()
                }
            }
        }
    }
    // then write Hyprland's part to match
    Timer {
        id: resetDone; interval: 300
        onTriggered: {
            SetHub.applySystem()
            const tools = "sh " + SetHub.quote(Quickshell.shellDir + "/../tools/"), p = pg.p
            if (pg.hadLook[0] !== p.cursorTheme || pg.hadLook[1] !== p.cursorSize) SetHub.sh(tools.slice(0, -1) + "lode-cursor.sh' apply " + SetHub.quote(p.cursorTheme) + " " + p.cursorSize)
            if (pg.hadLook[2] !== p.iconTheme) { Desk.flushNow(); SetHub.sh(tools.slice(0, -1) + "lode-icons.sh' apply " + SetHub.quote(p.iconTheme) + " auto") }
        }
    }
}
