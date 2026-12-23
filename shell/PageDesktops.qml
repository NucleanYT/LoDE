import Quickshell
import QtQuick
import QtQuick.Layouts

// Only on LonaOS: another desktop next to LoDE. /usr/lib/lonaos/lona-desktop does the work.
ColumnLayout {
    id: pg
    spacing: 14
    property var has: null          // id -> installed, null while looking
    property bool live: false       // started from the USB stick
    readonly property var list: [
        ["kde", "KDE Plasma", "Looks like Windows, with loads of settings"],
        ["gnome", "GNOME", "Simple and modern"],
        ["cinnamon", "Cinnamon", "Classic, like Linux Mint"],
        ["xfce", "XFCE", "Very light, good for old computers"]
    ]
    function look(): void {
        SetHub.sh("/usr/lib/lonaos/lona-desktop list", o => { const h = {}; for (const l of o.trim().split("\n")) { const w = l.split(" "); h[w[0]] = w[1] === "installed" } pg.has = h })
        SetHub.sh("[ -d /run/archiso ]", (o, c) => pg.live = c === 0)
    }
    Component.onCompleted: look()

    SetTitle { text: "Second desktop" }
    SetNote { text: "LoDE is always there. With another desktop next to it, you pick on the login screen which one to use. Your files and apps are the same in both." }
    SetNote { visible: pg.live; text: "This is for an installed LonaOS. Install it first, with Install LonaOS in the taskbar." }
    SetGroup {
        Repeater {
            model: pg.list
            SetRow {
                id: row
                required property var modelData
                readonly property bool there: pg.has?.[modelData[0]] ?? false
                text: modelData[1]; hint: there ? "Installed. Log out to switch to it." : modelData[2]
                SetButton {
                    enabled: pg.has !== null && !pg.live
                    text: row.there ? "Remove" : "Add"; strong: !row.there
                    onClicked: { SetHub.inTerminal("sudo /usr/lib/lonaos/lona-desktop " + (row.there ? "remove " : "add ") + row.modelData[0]); again.start() }
                }
            }
        }
    }
    SetNote { text: "Adding one downloads it and updates the rest of the system too, in a terminal that asks for your password. KDE and GNOME bring some apps of their own, so you'll see two of a few things in Start." }
    // the terminal works on its own, so look now and then whether it is done
    Timer { id: again; interval: 5000; repeat: true; onTriggered: pg.look() }
}
