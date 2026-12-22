import Quickshell
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: pg
    spacing: 14
    readonly property var p: Desk.prefs
    property string zone: ""
    property bool auto: true
    property var zones: []
    property string problem: ""
    function load(): void {
        SetHub.sh("timedatectl show -p Timezone -p NTP", out => {
            for (const l of out.split("\n")) { if (l.startsWith("Timezone=")) pg.zone = l.slice(9); if (l.startsWith("NTP=")) pg.auto = l.slice(4) === "yes" }
        })
    }
    Component.onCompleted: { load(); SetHub.sh("timedatectl list-timezones", out => pg.zones = out.split("\n").filter(x => x.includes("/"))) }
    SystemClock { id: clock; precision: SystemClock.Seconds }
    readonly property string fmt: (p.clock === "24" ? "HH:mm" : p.clock === "12" ? "h:mm AP" : Qt.locale().timeFormat(Locale.ShortFormat))

    SetTitle { text: "Date and time" }
    ColumnLayout {
        Layout.bottomMargin: 6; spacing: 0
        Label { text: Qt.locale().toString(clock.date, pg.fmt.replace("mm", "mm:ss")); font.pixelSize: 40; font.weight: Font.Bold }
        Label { text: Qt.locale().toString(clock.date, "dddd d MMMM yyyy"); color: Theme.muted; font.pixelSize: 15 }
    }
    SetNote { visible: pg.problem !== ""; text: pg.problem; color: "#b3261e" }
    SetGroup {
        SetRow {
            text: "Set the time automatically"
            hint: "From the internet"
            SetToggle { on: pg.auto; onFlipped: v => SetHub.sh("timedatectl set-ntp " + v, (o, c) => { pg.problem = c ? "That needs your password, and it wasn't given." : ""; pg.load() }) }
        }
        SetPick {
            text: "Time zone"
            hint: "Changing it asks for your password"
            options: pg.zones.map(z => [z, z.replace(/_/g, " ").replace(/\//g, " / ")])
            value: pg.zone
            none: pg.zone || "…"
            searchable: true
            onPicked: v => SetHub.sh("timedatectl set-timezone " + SetHub.quote(v), (o, c) => { pg.problem = c ? "That needs your password, and it wasn't given." : ""; pg.load() })
        }
    }
    SetGroup {
        heading: "Clock on the taskbar"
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
    SetGroup {
        heading: "Calendar"
        SetRow {
            text: "Week starts on"; hint: "Click the clock to open the calendar"
            SetChoice { options: [["", "Automatic"], ["monday", "Monday"], ["sunday", "Sunday"]]; value: pg.p.weekStart; onPicked: v => { pg.p.weekStart = v; Desk.save() } }
        }
    }
}
