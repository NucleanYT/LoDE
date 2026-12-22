import Quickshell
import Quickshell.Bluetooth
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: pg
    spacing: 14
    readonly property var ad: Bluetooth.defaultAdapter
    readonly property bool on: !!ad && ad.enabled
    readonly property var all: ad ? [...ad.devices.values].sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name)) : []
    readonly property var mine: all.filter(d => d.paired)
    readonly property var near: all.filter(d => !d.paired && d.deviceName)

    // look for devices while this page is open
    Binding { target: pg.ad; property: "discovering"; value: true; when: pg.on }

    function symbol(icon: string): string {      // Bluetooth's own names for kinds of devices
        return /head(set|phone)|audio/.test(icon) ? "headphones" : /phone/.test(icon) ? "phone" : /mouse|tablet/.test(icon) ? "pointer"
            : /keyboard/.test(icon) ? "keyboard" : /gaming|joystick/.test(icon) ? "gamepad" : /computer|video/.test(icon) ? "display" : "bluetooth"
    }
    function status(d: var): string {
        if (d.pairing) return "Pairing…"
        if (d.state === BluetoothDeviceState.Connecting) return "Connecting…"
        if (d.state === BluetoothDeviceState.Disconnecting) return "Disconnecting…"
        if (d.connected) return "Connected" + (d.batteryAvailable ? " · battery " + Math.round(d.battery * 100) + "%" : "")
        return d.paired ? "Paired" : ""
    }

    SetTitle { text: "Bluetooth" }
    SetGroup {
        SetRow {
            text: "Bluetooth"
            glyph: "bluetooth"
            hint: !pg.ad ? "No Bluetooth adapter found. Is the bluetooth service on? sudo systemctl enable --now bluetooth"
                : pg.ad.state === BluetoothAdapterState.Blocked ? "Blocked by airplane mode or a switch" : pg.on ? "On, visible as " + pg.ad.name : "Off"
            SetToggle { enabled: !!pg.ad && pg.ad.state !== BluetoothAdapterState.Blocked; on: pg.on; onFlipped: v => pg.ad.enabled = v }
        }
    }
    SetGroup {
        heading: "Your devices"
        visible: pg.on && pg.mine.length > 0
        Repeater {
            model: pg.mine
            SetRow {
                required property var modelData
                glyph: pg.symbol(modelData.icon)
                text: modelData.name
                hint: pg.status(modelData)
                SetButton { visible: !modelData.connected; text: "Forget"; onClicked: modelData.forget() }
                SetButton { text: modelData.connected ? "Disconnect" : "Connect"; strong: !modelData.connected
                    onClicked: modelData.connected ? modelData.disconnect() : modelData.connect() }
            }
        }
    }
    SetGroup {
        heading: "Nearby"
        visible: pg.on
        Repeater {
            model: pg.near
            SetRow {
                id: dev
                required property var modelData
                glyph: pg.symbol(modelData.icon)
                text: modelData.name
                hint: pg.status(modelData)
                Connections {
                    target: dev.modelData
                    function onPairedChanged() { if (dev.modelData.paired) { dev.modelData.trusted = true; dev.modelData.connect() } }
                }
                SetButton { text: dev.modelData.pairing ? "Cancel" : "Pair"; strong: !dev.modelData.pairing
                    onClicked: dev.modelData.pairing ? dev.modelData.cancelPair() : dev.modelData.pair() }
            }
        }
        SetRow { visible: !pg.near.length; text: "Looking for devices…"; hint: "Put your device in pairing mode" }
    }
}
