import Quickshell
import QtQuick
import QtQuick.Layouts

// Only on LonaOS: Windows apps, through Wine. /usr/lib/lonaos/lona-windows does the work.
ColumnLayout {
    id: pg
    spacing: 14
    readonly property string tool: "/usr/lib/lonaos/lona-windows"
    property int on: -1             // -1 while looking, 0 off, 1 on
    property bool ready: false      // the Windows drive has been made, so an app was opened before
    property bool live: false       // started from the USB stick
    property bool sure: false
    property string size: ""
    property string busy: ""
    function look(): void {
        SetHub.sh(tool + " status", o => {
            const was = pg.on; pg.on = o.startsWith("on") ? 1 : 0; pg.ready = !o.includes("new")
            if (was === 1 && pg.on === 0) SetHub.sh(pg.tool + " park", null)       // their entries in Start do nothing now
            if (pg.ready) SetHub.sh("du -sh --apparent-size \"${XDG_DATA_HOME:-$HOME/.local/share}/lonaos/windows\" 2>/dev/null | cut -f1", s => pg.size = s.trim().replace(/([KMG])$/, " $1B").replace(",", "."))
        })
        SetHub.sh("[ -d /run/archiso ]", (o, c) => pg.live = c === 0)
    }
    function tell(what: string, text: string): void { busy = text; SetHub.sh(tool + " " + what, () => { pg.busy = ""; pg.look() }) }
    Component.onCompleted: look()

    SetTitle { text: "Windows apps" }
    SetNote { text: "Open programs made for Windows with a double-click, like .exe and .msi files. Many work, but not all: games with anti-cheat, programs with their own drivers and the newest Office usually don't." }
    SetNote { visible: pg.live; text: "This is for an installed LonaOS. Install it first, with Install LonaOS in the taskbar." }
    SetGroup {
        SetRow {
            text: "Windows apps"
            hint: pg.on < 0 ? "Looking…" : pg.on ? "Turned on. Double-click a program in Files to open it." : "Turned off. It downloads about 210 MB and takes about 1.5 GB of space."
            SetButton {
                enabled: pg.on >= 0 && !pg.live && !pg.busy
                text: pg.on === 1 ? "Turn off" : "Turn on"; strong: pg.on !== 1
                onClicked: { SetHub.inTerminal("sudo " + pg.tool + (pg.on === 1 ? " remove" : " add")); again.start() }
            }
        }
    }
    SetGroup {
        visible: pg.on === 1
        SetRow { text: "Remove an app"; hint: "Opens the list of Windows apps you installed"; SetButton { text: "Open list"; enabled: !pg.busy; onClicked: pg.tell("apps", "Opening the list…") } }
        SetRow { text: "Drive C:"; hint: "Where Windows apps live, in Files" + (pg.size ? ". Uses " + pg.size : ""); SetButton { text: "Open"; enabled: !pg.busy; onClicked: pg.tell("drive", "") } }
        SetRow { text: "Wine's own settings"; hint: "For when an app asks for a certain version of Windows"; SetButton { text: "Open"; enabled: !pg.busy; onClicked: pg.tell("config", "Opening…") } }
    }
    SetGroup {
        visible: pg.ready
        SetRow {
            text: "Start over"
            hint: pg.sure ? "Sure? Every Windows app and what it saved on drive C: is erased. Your Documents, Pictures and other folders stay." : "Erases all Windows apps, for when nothing works any more"
            SetButton { visible: pg.sure; text: "Keep them"; onClicked: pg.sure = false }
            SetButton { text: pg.sure ? "Erase" : "Start over"; strong: pg.sure; enabled: !pg.busy; onClicked: { if (!pg.sure) { pg.sure = true; return } pg.sure = false; pg.tell("reset", "Erasing…") } }
        }
    }
    SetNote { visible: pg.busy !== ""; text: pg.busy }
    SetNote { visible: pg.on === 0; text: "Turning it on or off happens in a terminal that asks for your password, and updates the rest of the system too. Apps you installed stay in your home folder and come back when you turn it on again." }
    // the terminal works on its own, so look now and then whether it is done
    Timer { id: again; interval: 5000; repeat: true; onTriggered: pg.look() }
}
