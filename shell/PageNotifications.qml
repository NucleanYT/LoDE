import Quickshell
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: pg
    spacing: 14
    readonly property var p: Desk.prefs
    SetTitle { text: "Notifications" }
    SetGroup {
        SetRow {
            text: "Do not disturb"
            icon: "notifications-disabled"
            hint: "Hide notification pop-ups. Urgent ones, like a low battery, still show."
            SetToggle { on: pg.p.doNotDisturb; onFlipped: v => { pg.p.doNotDisturb = v; Desk.save() } }
        }
        SetRow {
            text: "Show pop-ups for"
            hint: "Apps can ask for longer. Hover over a pop-up to keep it."
            SetChoice { enabled: !pg.p.doNotDisturb; options: [[3, "3 s"], [5, "5 s"], [8, "8 s"], [12, "12 s"]]; value: pg.p.notifySeconds; onPicked: v => { pg.p.notifySeconds = v; Desk.save() } }
        }
        SetRow {
            text: "Try it"
            hint: "Send a notification to see how it looks"
            SetButton {
                text: "Send a test"
                onClicked: SetHub.sh("gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify Settings 'uint32 0' preferences-system 'This is a notification' 'They show up in the corner like this.' '@as []' '@a{sv} {}' 'int32 5000'")
            }
        }
    }
}
