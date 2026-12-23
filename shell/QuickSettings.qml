// Quick settings, like on Windows: click the Wi-Fi, sound and battery icons next to the clock (or press Win + A).
// Buttons for the things you switch often, sliders for brightness and sound, and a way into Settings.
// Right-click a button (or click its arrow) to open its page in Settings.
import Quickshell
import Quickshell.Wayland
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: root
    readonly property bool open: Desk.quickOpen
    readonly property var p: Desk.prefs
    WlrLayershell.namespace: "lode-quick"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    screen: Desk.panelScreen ?? Quickshell.screens[0] ?? null
    exclusionMode: ExclusionMode.Ignore
    anchors { left: true; right: true; top: true; bottom: true }
    color: "transparent"
    // stays on screen until it has slid away
    Spring { id: glide; target: root.open ? 1 : 0; response: root.open ? 0.46 : 0.3; damping: root.open ? 0.8 : 1 }
    visible: open || glide.value > 0.004
    onOpenChanged: if (open) { readBack(); card.forceActiveFocus() }

    // ---------- what is switched on
    readonly property var wifiDev: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wifiNow: wifiDev ? wifiDev.networks.values.find(n => n.connected) ?? null : null
    readonly property var ad: Bluetooth.defaultAdapter
    readonly property var btOn: ad ? [...ad.devices.values].filter(d => d.connected) : []
    readonly property var audio: Pipewire.defaultAudioSink?.audio ?? null
    readonly property var bat: UPower.displayDevice
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    // dark mode and brightness are read from the system each time the panel opens
    property bool dark: false
    property int bright: -1
    function readBack(): void {
        SetHub.sh("gsettings get org.gnome.desktop.interface color-scheme", o => root.dark = o.includes("dark"))
        SetHub.sh("brightnessctl -c backlight -m", (o, c) => root.bright = c === 0 && o.trim() ? parseInt(o.split(",")[3]) : -1)
    }
    property bool watching: false
    onVisibleChanged: if (visible !== watching) { watching = visible; KeyLight.watchers += visible ? 1 : -1 }
    function setDark(v: bool): void {
        dark = v
        p.darkShell = p.darkApps = v ? "on" : "off"; Desk.save()
        SetHub.sh(Desk.darkScript(v), o => root.dark = o.includes("dark"))
    }
    function page(name: string): void { Desk.quickOpen = false; Desk.openSettings(name) }

    // A button in the grid. Wide buttons with a page get an arrow on the right, like on Windows.
    component Quick: Item {
        id: q
        property string label
        property string hint: ""
        property string icon
        property bool on
        property bool usable: true
        property string more: ""        // a Settings page
        signal flipped
        property int turn: 0            // its place in the grid: later ones arrive a moment later
        readonly property real come: Math.max(0, Math.min(1, glide.value * 2.1 - 0.35 - turn * 0.13))
        transform: Translate { y: (1 - q.come) * 16 }
        Layout.fillWidth: true; Layout.preferredHeight: 98
        opacity: (usable ? 1 : 0.45) * come
        Rectangle {
            id: pill
            width: parent.width; height: 52; radius: 16
            color: q.on ? (main.containsMouse || side.containsMouse ? Theme.tone("#3a3a3d") : Theme.ink) : main.containsMouse || side.containsMouse ? Theme.hover : Theme.tone("#e4e4e9")
            border { width: q.on ? 0 : 1; color: Theme.tone("#18000000") }
            scale: squeeze.value
            Spring { id: squeeze; target: main.pressed ? 0.92 : 1; response: 0.3; damping: 0.55 }
            Behavior on color { ColorAnimation { duration: Theme.fast } }
            Image {
                anchors { verticalCenter: parent.verticalCenter; horizontalCenter: parent.horizontalCenter; horizontalCenterOffset: q.more ? -13 : 0 }
                width: 22; height: 22; sourceSize: Qt.size(44, 44)
                source: Theme.asset(q.icon + (q.on ? "-light.svg" : ".svg"))
            }
            Rectangle { visible: q.more !== ""; x: parent.width - 34; y: 12; width: 1; height: 28; color: q.on ? Theme.tone("#40ffffff") : Theme.tone("#26000000") }
            Image {
                visible: q.more !== ""; x: parent.width - 27; anchors.verticalCenter: parent.verticalCenter
                width: 16; height: 16; sourceSize: Qt.size(32, 32); source: Theme.asset("chevron" + (q.on ? "-light.svg" : ".svg"))
            }
            MouseArea {
                id: main
                anchors { fill: parent; rightMargin: q.more ? 34 : 0 }
                hoverEnabled: true; enabled: q.usable; cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: e => e.button === Qt.RightButton && q.more ? root.page(q.more) : q.flipped()
            }
            MouseArea {
                id: side
                visible: q.more !== ""
                anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
                width: 34; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: root.page(q.more)
            }
        }
        Label { anchors { top: pill.bottom; topMargin: 7; left: parent.left; right: parent.right } horizontalAlignment: Text.AlignHCenter; text: q.label; font.pixelSize: 13 }
        Label { anchors { top: pill.bottom; topMargin: 25; left: parent.left; right: parent.right } horizontalAlignment: Text.AlignHCenter; text: q.hint; color: Theme.muted; font.pixelSize: 11 }
    }

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: Desk.quickOpen = false }

    // slides up out of the taskbar, like Start
    Item {
        id: clip
        width: root.width; height: root.height - 60
        clip: true
        Rectangle {
            id: card
            width: Math.min(384, root.width - 16)
            height: box.implicitHeight + 28 + 56
            x: root.width - width - 8
            // 0: under the taskbar, 1: open
            readonly property real shown: glide.value
            y: clip.height + 4 - shown * (height + 12)
            // it grows a little while it comes up, from its bottom edge
            transform: Scale { origin.x: card.width / 2; origin.y: card.height; xScale: 0.94 + 0.06 * Math.min(1, glide.value); yScale: xScale }
            radius: 22
            color: Theme.glass
            border { width: 1; color: Theme.tone("#30000000") }
            MouseArea { anchors.fill: parent }
            focus: root.open
            Keys.onEscapePressed: Desk.quickOpen = false

            ColumnLayout {
                id: box
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                spacing: 6

                GridLayout {
                    Layout.fillWidth: true
                    columns: 3; columnSpacing: 10; rowSpacing: 4
                    Quick {
                        turn: 0
                        label: "Wi-Fi"; icon: Networking.wifiEnabled ? "wifi" : "wifi-off"; more: "PageWifi"
                        usable: !!root.wifiDev && Networking.wifiHardwareEnabled
                        on: !!root.wifiDev && Networking.wifiEnabled
                        hint: !root.wifiDev ? "No adapter" : !Networking.wifiEnabled ? "Off" : root.wifiNow ? root.wifiNow.name : "Not connected"
                        onFlipped: Networking.wifiEnabled = !Networking.wifiEnabled
                    }
                    Quick {
                        turn: 1
                        label: "Bluetooth"; icon: "bluetooth"; more: "PageBluetooth"
                        usable: !!root.ad && root.ad.state !== BluetoothAdapterState.Blocked
                        on: !!root.ad && root.ad.enabled
                        hint: !root.ad ? "No adapter" : !root.ad.enabled ? "Off" : root.btOn.length === 1 ? root.btOn[0].name : root.btOn.length ? root.btOn.length + " devices" : "On"
                        onFlipped: root.ad.enabled = !root.ad.enabled
                    }
                    Quick {
                        turn: 2
                        label: "Do not disturb"; icon: "bell-off"; more: "PageNotifications"
                        on: root.p.doNotDisturb; hint: on ? "On" : "Off"
                        onFlipped: { root.p.doNotDisturb = !root.p.doNotDisturb; Desk.save() }
                    }
                    Quick {
                        turn: 3
                        label: "Night light"; icon: "night"; more: "PageDisplay"
                        on: root.p.nightLight; hint: on ? "On" : "Off"
                        onFlipped: { root.p.nightLight = !root.p.nightLight; Desk.save() }
                    }
                    Quick {
                        turn: 4
                        label: "Dark mode"; icon: "contrast"; more: "PagePersonalize"
                        // both the taskbar and apps; when only one of them is dark, a click makes both dark
                        on: root.dark && Desk.darkShell; hint: on ? "On" : root.dark ? "Apps only" : Desk.darkShell ? "Taskbar only" : "Off"
                        onFlipped: root.setDark(!on)
                    }
                    Quick {
                        turn: 5
                        label: "Tiling"; icon: "tiles"
                        on: root.p.tiling; hint: on ? "Win + T" : "Off"
                        onFlipped: { root.p.tiling = !root.p.tiling; Desk.save(); SetHub.applySystem() }
                    }
                }

                // brightness, only on screens the computer can dim (laptops)
                RowLayout {
                    visible: root.bright >= 0
                    Layout.fillWidth: true; Layout.topMargin: 4; spacing: 12
                    Image { Layout.preferredWidth: 22; Layout.preferredHeight: 22; Layout.leftMargin: 6; sourceSize: Qt.size(44, 44); source: Theme.asset("sun.svg") }
                    SetSlider {
                        Layout.fillWidth: true; from: 1; to: 100; value: Math.max(1, root.bright)
                        onMoved: v => { root.bright = Math.round(v); SetHub.sh("brightnessctl -c backlight set " + root.bright + "%") }
                    }
                    Label { Layout.preferredWidth: 40; text: root.bright + "%"; color: Theme.muted; horizontalAlignment: Text.AlignRight }
                }
                // the keyboard's light, on laptops that have one
                RowLayout {
                    visible: KeyLight.there
                    Layout.fillWidth: true; Layout.topMargin: 4; spacing: 12
                    Tile {
                        Layout.preferredWidth: 34; Layout.preferredHeight: 34; radius: 12
                        onClicked: KeyLight.set(KeyLight.level > 0 ? 0 : Math.ceil(KeyLight.max * 2 / 3))
                        Image { anchors.centerIn: parent; width: 22; height: 22; sourceSize: Qt.size(44, 44); source: Theme.asset("keyglow.svg"); opacity: KeyLight.level > 0 ? 1 : 0.45 }
                    }
                    SetSlider { Layout.fillWidth: true; from: 0; to: Math.max(1, KeyLight.max); value: Math.max(0, KeyLight.level); onMoved: v => KeyLight.set(v) }
                    Label { Layout.preferredWidth: 40; text: Math.round(Math.max(0, KeyLight.level) / Math.max(1, KeyLight.max) * 100) + "%"; color: Theme.muted; horizontalAlignment: Text.AlignRight }
                }
                RowLayout {
                    visible: root.audio !== null
                    Layout.fillWidth: true; Layout.topMargin: 4; spacing: 12
                    Tile {
                        Layout.preferredWidth: 34; Layout.preferredHeight: 34; radius: 12
                        onClicked: if (root.audio) root.audio.muted = !root.audio.muted
                        Image { anchors.centerIn: parent; width: 22; height: 22; sourceSize: Qt.size(44, 44); source: Theme.asset(root.audio?.muted ? "mute.svg" : "volume.svg") }
                    }
                    SetSlider {
                        Layout.fillWidth: true; from: 0; to: 1; value: root.audio?.volume ?? 0
                        opacity: root.audio?.muted ? 0.5 : 1
                        onMoved: v => { if (root.audio) { root.audio.volume = v; root.audio.muted = false } }
                    }
                    Label { Layout.preferredWidth: 40; text: Math.round((root.audio?.volume ?? 0) * 100) + "%"; color: Theme.muted; horizontalAlignment: Text.AlignRight }
                }
            }

            // the strip along the bottom: battery, Settings
            Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1 }
                height: 54
                radius: 21
                color: Theme.tone("#e8e8ec")
                Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top } height: 21; color: parent.color }
                Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top } height: 1; color: Theme.tone("#18000000") }
                Row {
                    visible: root.bat?.ready && root.bat.isLaptopBattery
                    x: 18; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 26; height: 14; radius: 5; color: "transparent"; border { width: 1.5; color: Theme.ink }
                        Rectangle { x: 3; y: 3; height: 8; radius: 2.5; width: Math.max(3, 20 * (root.bat?.percentage ?? 0)); color: Theme.ink }
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Math.round((root.bat?.percentage ?? 0) * 100) + "%" + (root.bat?.state === UPowerDeviceState.Charging ? " · charging" : "")
                    }
                }
                Tile {
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    width: 38; height: 36
                    onClicked: root.page("")
                    Image { anchors.centerIn: parent; width: 20; height: 20; sourceSize: Qt.size(40, 40); source: Theme.asset("settings.svg") }
                }
            }
        }
    }
}
