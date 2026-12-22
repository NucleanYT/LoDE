import Quickshell
import Quickshell.Networking
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: pg
    spacing: 14
    readonly property var devs: Networking.devices.values
    readonly property var wifi: devs.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wired: devs.filter(d => d.type === DeviceType.Wired)
    readonly property var nets: wifi ? [...wifi.networks.values].filter(n => n.name)
        .sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength)) : []
    readonly property var now: nets.find(n => n.connected) ?? null
    property var asking: null      // the network waiting for its password
    property string problem: ""

    // look for networks while this page is open
    Binding { target: pg.wifi; property: "scannerEnabled"; value: true; when: !!pg.wifi && Networking.wifiEnabled }

    function open(n: var): bool { return n.security === WifiSecurityType.Open || n.security === WifiSecurityType.Owe }
    function join(n: var): void {
        problem = ""
        if (n.known || open(n)) n.connect()
        else asking = n
    }
    function bars(n: var): string {
        const s = n.signalStrength
        return "network-wireless-signal-" + (s > 0.75 ? "excellent" : s > 0.5 ? "good" : s > 0.25 ? "ok" : "weak")
    }

    SetTitle { text: "Wi-Fi" }
    SetGroup {
        SetRow {
            text: "Wi-Fi"
            icon: "network-wireless"
            hint: !pg.wifi ? "No Wi-Fi adapter found" : !Networking.wifiHardwareEnabled ? "Turned off by a switch or airplane mode on this computer"
                : !Networking.wifiEnabled ? "Off" : pg.now ? "Connected to " + pg.now.name : "Not connected"
            SetToggle { enabled: !!pg.wifi && Networking.wifiHardwareEnabled; on: Networking.wifiEnabled; onFlipped: v => Networking.wifiEnabled = v }
        }
    }
    SetNote { visible: pg.problem !== ""; text: pg.problem; color: "#b3261e" }
    SetGroup {
        heading: "Networks"
        visible: !!pg.wifi && Networking.wifiEnabled
        Repeater {
            model: pg.nets
            ColumnLayout {
                id: net
                required property var modelData
                Layout.fillWidth: true
                spacing: 0
                Connections {
                    target: net.modelData
                    function onConnectionFailed(reason) {
                        if (reason === ConnectionFailReason.NoSecrets) { pg.asking = net.modelData; pg.problem = "Wrong password for " + net.modelData.name + ". Try again." }
                        else pg.problem = "Couldn't connect to " + net.modelData.name + "."
                    }
                }
                SetRow {
                    icon: pg.bars(net.modelData)
                    text: net.modelData.name
                    hint: [net.modelData.state === ConnectionState.Connecting ? "Connecting…" : net.modelData.state === ConnectionState.Disconnecting ? "Disconnecting…"
                        : net.modelData.connected ? "Connected" : net.modelData.known ? "Saved" : "",
                        pg.open(net.modelData) ? "Open" : "Secured", Math.round(net.modelData.signalStrength * 100) + "% signal"].filter(x => x).join(" · ")
                    line: pg.asking !== net.modelData
                    SetButton { visible: net.modelData.known && !net.modelData.connected; text: "Forget"; onClicked: net.modelData.forget() }
                    SetButton {
                        text: net.modelData.connected ? "Disconnect" : "Connect"; strong: !net.modelData.connected
                        enabled: !net.modelData.stateChanging
                        onClicked: net.modelData.connected ? net.modelData.disconnect() : pg.join(net.modelData)
                    }
                }
                RowLayout {
                    visible: pg.asking === net.modelData
                    Layout.fillWidth: true; Layout.leftMargin: 58; Layout.rightMargin: 16; Layout.bottomMargin: 14
                    spacing: 8
                    SetField { id: pass; Layout.fillWidth: true; secret: true; placeholder: "Password"; onAccepted: go.clicked()
                        onVisibleChanged: if (visible) grab() }
                    SetButton { text: "Cancel"; onClicked: pg.asking = null }
                    SetButton { id: go; text: "Join"; strong: true; enabled: pass.text.length >= 8
                        onClicked: if (enabled) { net.modelData.connectWithPsk(pass.text); pass.text = ""; pg.asking = null; pg.problem = "" } }
                }
            }
        }
        SetRow { visible: !pg.nets.length; text: "Looking for networks…" }
    }
    SetGroup {
        heading: "Cable"
        visible: pg.wired.length > 0
        Repeater {
            model: pg.wired
            SetRow {
                required property var modelData
                icon: "network-wired"
                text: "Ethernet (" + modelData.name + ")"
                hint: modelData.connected ? "Connected" + (modelData.address ? " · " + modelData.address : "") : "No cable plugged in"
            }
        }
    }
}
