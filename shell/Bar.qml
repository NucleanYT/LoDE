import Quickshell
import Quickshell.Wayland
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: bar
    WlrLayershell.namespace: "lode-bar"
    anchors { left: true; right: true; bottom: true }
    margins { left: 8; right: 8; bottom: 8 }
    implicitHeight: 52
    exclusiveZone: 52
    color: "transparent"

    readonly property bool panelHere: (Desk.panelScreen ?? Quickshell.screens[0]) === screen      // Start and the panels are on this screen

    // Pinned apps that have no window yet, followed by every open window.
    readonly property var windows: ToplevelManager.toplevels.values
    readonly property var openIds: windows.map(w => Desk.entryFor(w.appId)?.id ?? w.appId)
    readonly property var idlePins: DesktopEntries.applications.values.length ? Desk.pinned.filter(id => !openIds.includes(id) && DesktopEntries.byId(id)) : []
    readonly property bool tight: !Desk.prefs.appNames || windows.length > Math.max(3, (width - 420) / 184)

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: Theme.glass
        border { width: 1; color: Theme.tone("#30000000") }

        RowLayout {
            anchors { fill: parent; leftMargin: 7; rightMargin: 10 }
            spacing: 4

            Tile {
                Layout.preferredWidth: 46; Layout.preferredHeight: 38
                on: Desk.startOpen && bar.panelHere
                onClicked: { Desk.panelScreen = bar.screen; Desk.startOpen = !Desk.startOpen }
                Image { anchors.centerIn: parent; width: 25; height: 25; sourceSize: Qt.size(50, 50); source: Theme.asset("logo-dark.svg") }
            }

            Repeater {
                model: bar.idlePins
                Tile {
                    required property string modelData
                    readonly property var entry: DesktopEntries.byId(modelData)
                    Layout.preferredWidth: 44; Layout.preferredHeight: 38
                    onClicked: e => e.button === Qt.RightButton ? menu.openFor(this, null, entry) : Desk.launch(entry)
                    AppIcon { anchors.centerIn: parent; icon: parent.parent.entry?.icon ?? ""; name: parent.parent.entry?.name ?? "?" }
                }
            }

            Repeater {
                model: ToplevelManager.toplevels
                Tile {
                    id: task
                    required property var modelData
                    readonly property var entry: Desk.entryFor(modelData.appId)
                    readonly property bool hiddenAway: Desk.isMinimized(modelData)
                    readonly property bool front: modelData.activated && !hiddenAway
                    property bool born: false
                    Component.onCompleted: born = true
                    Layout.preferredHeight: 38
                    Layout.preferredWidth: !born ? 0 : bar.tight ? 46 : 176
                    Layout.minimumWidth: 0
                    clip: true
                    on: front
                    opacity: born ? 1 : 0
                    Behavior on Layout.preferredWidth { NumberAnimation { duration: Theme.slow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
                    Behavior on opacity { NumberAnimation { duration: Theme.slow } }
                    onClicked: e => {
                        if (e.button === Qt.RightButton) menu.openFor(task, modelData, entry)
                        else if (e.button === Qt.MiddleButton) modelData.close()
                        else Desk.toggle(modelData)
                    }
                    AppIcon {
                        id: ico
                        x: 10; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: -1
                        icon: task.entry?.icon ?? task.modelData.appId; name: task.entry?.name ?? task.modelData.appId ?? "?"
                        opacity: task.hiddenAway ? 0.55 : 1
                    }
                    Label {
                        visible: !bar.tight
                        anchors { left: ico.right; leftMargin: 9; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter; verticalCenterOffset: -1 }
                        text: task.modelData.title || task.entry?.name || task.modelData.appId
                        color: task.hiddenAway ? Theme.muted : Theme.ink
                    }
                    Rectangle {
                        anchors { bottom: parent.bottom; bottomMargin: 2; horizontalCenter: parent.horizontalCenter }
                        height: 3; radius: 2
                        width: task.front ? 20 : 6
                        color: task.front ? Theme.ink : Theme.tone("#86868b")
                        Behavior on width { NumberAnimation { duration: Theme.slow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
                    }
                }
            }

            Item { Layout.fillWidth: true }

            Repeater {
                model: SystemTray.items
                Tile {
                    id: trayTile
                    required property var modelData
                    Layout.preferredWidth: 34; Layout.preferredHeight: 38
                    onClicked: e => {
                        if (e.button === Qt.LeftButton && !modelData.onlyMenu) modelData.activate()
                        else if (e.button === Qt.MiddleButton) modelData.secondaryActivate()
                        else if (modelData.hasMenu) { const p = trayTile.mapToItem(null, 0, 0); modelData.display(bar, p.x, p.y) }
                    }
                    Image { anchors.centerIn: parent; width: 18; height: 18; sourceSize: Qt.size(36, 36); source: trayTile.modelData.icon }
                }
            }

            // Wi-Fi, sound and battery in one button; it opens quick settings. Scroll on it to change the volume.
            Tile {
                id: quick
                readonly property var audio: Pipewire.defaultAudioSink?.audio ?? null
                readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
                readonly property var bat: UPower.displayDevice
                Layout.preferredWidth: quickRow.implicitWidth + 22; Layout.preferredHeight: 38
                on: Desk.quickOpen && bar.panelHere
                onClicked: { Desk.panelScreen = bar.screen; Desk.quickOpen = !Desk.quickOpen }
                // 5% per wheel notch (120), in proportion for touchpads and smooth wheels
                mouse.onWheel: w => { if (audio && w.angleDelta.y) { audio.volume = Math.max(0, Math.min(1, audio.volume + w.angleDelta.y / 120 * 0.05)); audio.muted = false } }
                PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
                Row {
                    id: quickRow
                    anchors.centerIn: parent; spacing: 10
                    Image {
                        visible: quick.wifi !== null; anchors.verticalCenter: parent.verticalCenter
                        width: 18; height: 18; sourceSize: Qt.size(36, 36)
                        source: Theme.asset(Networking.wifiEnabled ? "wifi.svg" : "wifi-off.svg")
                        opacity: Networking.wifiEnabled && !quick.wifi?.networks.values.some(n => n.connected) ? 0.45 : 1
                    }
                    Image {
                        visible: quick.audio !== null; anchors.verticalCenter: parent.verticalCenter
                        width: 19; height: 19; sourceSize: Qt.size(38, 38); source: Theme.asset(quick.audio?.muted ? "mute.svg" : "volume.svg")
                    }
                    Row {
                        visible: quick.bat?.ready && quick.bat.isLaptopBattery
                        anchors.verticalCenter: parent.verticalCenter; spacing: 6
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 24; height: 13; radius: 4.5; color: "transparent"; border { width: 1.5; color: Theme.ink }
                            Rectangle { x: 3; y: 3; height: 7; radius: 2; width: Math.max(3, 18 * (quick.bat?.percentage ?? 0)); color: Theme.ink }
                        }
                        Label { visible: Desk.prefs.batteryPercent; anchors.verticalCenter: parent.verticalCenter; text: Math.round((quick.bat?.percentage ?? 0) * 100) + "%" }
                    }
                    // nothing to show (a desktop without Wi-Fi or sound yet): still a way in
                    Image {
                        visible: quick.wifi === null && quick.audio === null && !(quick.bat?.ready && quick.bat.isLaptopBattery)
                        anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; sourceSize: Qt.size(36, 36); source: Theme.asset("settings.svg")
                    }
                }
            }

            // the clock opens the calendar; right-click it for Date and time in Settings
            Tile {
                id: clockTile
                readonly property var p: Desk.prefs
                readonly property string fmt: {
                    const f = p.clock === "24" ? "HH:mm" : p.clock === "12" ? "h:mm AP" : Qt.locale().timeFormat(Locale.ShortFormat)
                    return p.clockSeconds ? f.replace("mm", "mm:ss") : f
                }
                Layout.preferredWidth: clockCol.implicitWidth + 20; Layout.preferredHeight: 40
                on: Desk.calendarOpen && bar.panelHere
                onClicked: e => { if (e.button === Qt.RightButton) Desk.openSettings("PageTime"); else { Desk.panelScreen = bar.screen; Desk.calendarOpen = !Desk.calendarOpen } }
                SystemClock { id: clock; precision: clockTile.p.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes }
                Column {
                    id: clockCol
                    anchors.centerIn: parent
                    Label { anchors.right: parent.right; text: Qt.locale().toString(clock.date, clockTile.fmt); font.weight: Font.DemiBold }
                    Label { visible: clockTile.p.clockDate; anchors.right: parent.right; text: Qt.locale().toString(clock.date, "ddd d MMM"); color: Theme.muted; font.pixelSize: 12 }
                }
            }
        }
    }

    TaskMenu { id: menu; panel: bar }
}
