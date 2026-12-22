import Quickshell
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: pg
    spacing: 14
    readonly property var p: Desk.prefs
    readonly property var bat: UPower.displayDevice
    readonly property bool laptop: bat?.isLaptopBattery ?? false
    property bool hasIdle: true
    property bool hasProfiles: false
    Component.onCompleted: {
        SetHub.sh("command -v hypridle", (o, c) => pg.hasIdle = c === 0)
        SetHub.sh("busctl --system status net.hadess.PowerProfiles >/dev/null 2>&1 || busctl --system status org.freedesktop.UPower.PowerProfiles >/dev/null 2>&1", (o, c) => pg.hasProfiles = c === 0)
    }
    function time(s: real): string {
        if (!s) return ""
        const h = Math.floor(s / 3600), m = Math.round(s % 3600 / 60)
        return (h ? h + " h " : "") + m + " min"
    }
    readonly property var minutes: [[1, "1 minute"], [2, "2 minutes"], [5, "5 minutes"], [10, "10 minutes"], [15, "15 minutes"], [30, "30 minutes"], [60, "1 hour"], [120, "2 hours"], [0, "Never"]]

    SetTitle { text: "Power and battery" }
    SetGroup {
        visible: pg.laptop
        heading: "Battery"
        SetRow {
            icon: pg.bat?.iconName ?? "battery"
            text: Math.round((pg.bat?.percentage ?? 0) * 100) + "%"
            hint: pg.bat?.state === UPowerDeviceState.Charging ? "Charging" + (pg.bat.timeToFull ? ", full in " + pg.time(pg.bat.timeToFull) : "")
                : pg.bat?.state === UPowerDeviceState.FullyCharged ? "Fully charged"
                : pg.bat?.timeToEmpty ? "About " + pg.time(pg.bat.timeToEmpty) + " left" : "On battery"
        }
    }
    SetGroup {
        visible: pg.hasProfiles
        heading: "Power mode"
        SetRow {
            text: "Power mode"
            hint: PowerProfiles.profile === PowerProfile.PowerSaver ? "Longer battery, a bit slower" : PowerProfiles.profile === PowerProfile.Performance ? "Fastest, uses more power" : "A good mix of speed and power use"
            SetChoice {
                options: [[PowerProfile.PowerSaver, "Saver"], [PowerProfile.Balanced, "Balanced"]].concat(PowerProfiles.hasPerformanceProfile ? [[PowerProfile.Performance, "Performance"]] : [])
                value: PowerProfiles.profile
                onPicked: v => PowerProfiles.profile = v
            }
        }
    }
    SetGroup {
        heading: "When the computer is idle"
        SetNote { visible: !pg.hasIdle; Layout.margins: 18; text: "These need hypridle: sudo pacman -S hypridle" }
        SetPick {
            enabled: pg.hasIdle
            text: "Turn off the screen after"
            options: pg.minutes
            value: pg.p.screenOff
            searchable: false
            onPicked: v => { pg.p.screenOff = v; Desk.save() }
        }
        SetPick {
            enabled: pg.hasIdle
            text: "Sleep after"
            hint: "Your work stays open while the computer sleeps"
            options: pg.minutes
            value: pg.p.sleepAfter
            searchable: false
            onPicked: v => { pg.p.sleepAfter = v; Desk.save() }
        }
    }
    SetGroup {
        heading: "Now"
        SetRow {
            text: "Sleep"
            SetButton { text: "Sleep now"; onClicked: SetHub.sh("systemctl suspend") }
        }
    }
}
