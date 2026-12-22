import Quickshell
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: pg
    spacing: 14
    readonly property var p: Desk.prefs
    SetTitle { text: "Start and taskbar" }
    SetGroup {
        heading: "Start"
        SetRow {
            text: "Where Start opens"
            SetChoice { options: [["", "Above the Start button"], ["center", "Middle"]]; value: pg.p.start === "center" ? "center" : ""; onPicked: v => { pg.p.start = v; Desk.save() } }
        }
        SetRow {
            text: "Size"
            hint: pg.p.startWidth > 0 || pg.p.startHeight > 0 ? `${pg.p.startWidth || "normal"} × ${pg.p.startHeight || "normal"}. Drag the top or side edge of Start to change it.` : "Normal. Drag the top or side edge of Start to change it."
            SetButton { text: "Reset"; enabled: pg.p.startWidth > 0 || pg.p.startHeight > 0; onClicked: { pg.p.startWidth = 0; pg.p.startHeight = 0; Desk.save() } }
        }
    }
    SetGroup {
        heading: "Taskbar"
        SetRow {
            text: "Dark taskbar and Start"
            hint: "Dark apps are in Personalize"
            SetToggle { on: Desk.darkShell; onFlipped: v => { pg.p.darkShell = v ? "on" : "off"; Desk.save() } }
        }
        SetRow {
            text: "Show app names"
            hint: "Next to the icons of open windows, while there is room"
            SetToggle { on: pg.p.appNames; onFlipped: v => { pg.p.appNames = v; Desk.save() } }
        }
        SetRow {
            visible: UPower.displayDevice?.isLaptopBattery ?? false
            text: "Show battery percentage"
            SetToggle { on: pg.p.batteryPercent; onFlipped: v => { pg.p.batteryPercent = v; Desk.save() } }
        }
    }
    SetGroup {
        heading: "Clock"
        SetRow {
            text: "Time format"
            SetChoice { options: [["", "Automatic"], ["24", "24-hour"], ["12", "12-hour"]]; value: pg.p.clock; onPicked: v => { pg.p.clock = v; Desk.save() } }
        }
        SetRow {
            text: "Show seconds"
            SetToggle { on: pg.p.clockSeconds; onFlipped: v => { pg.p.clockSeconds = v; Desk.save() } }
        }
        SetRow {
            text: "Show the date"
            SetToggle { on: pg.p.clockDate; onFlipped: v => { pg.p.clockDate = v; Desk.save() } }
        }
    }
    SetNote { text: "Pinned apps show first in Start and stay on the taskbar. To pin another app, right-click it in Start." }
    SetGroup {
        heading: "Pinned apps"
        Repeater {
            model: pg.p.pinned
            SetRow {
                required property string modelData
                required property int index
                readonly property var entry: DesktopEntries.applications.values.find(a => a.id === modelData) ?? null
                text: entry?.name ?? modelData
                hint: entry ? "" : "Not installed"
                icon: entry?.icon ?? "application-x-executable"
                SetButton { text: "Up"; enabled: index > 0; onClicked: { const l = [...pg.p.pinned]; l.splice(index - 1, 0, l.splice(index, 1)[0]); pg.p.pinned = l; Desk.save() } }
                SetButton { text: "Down"; enabled: index < pg.p.pinned.length - 1; onClicked: { const l = [...pg.p.pinned]; l.splice(index + 1, 0, l.splice(index, 1)[0]); pg.p.pinned = l; Desk.save() } }
                SetButton { text: "Unpin"; onClicked: Desk.togglePin(modelData) }
            }
        }
        SetRow { visible: !pg.p.pinned.length; text: "Nothing pinned yet" }
    }
}
