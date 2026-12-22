import Quickshell
import Quickshell.Wayland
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

    // Pinned apps that have no window yet, followed by every open window.
    readonly property var windows: ToplevelManager.toplevels.values
    readonly property var openIds: windows.map(w => Desk.entryFor(w.appId)?.id ?? w.appId)
    readonly property var idlePins: DesktopEntries.applications.values.length ? Desk.pinned.filter(id => !openIds.includes(id) && DesktopEntries.byId(id)) : []
    readonly property bool tight: !Desk.prefs.appNames || windows.length > Math.max(3, (width - 420) / 184)

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: Theme.glass
        border { width: 1; color: "#30000000" }

        RowLayout {
            anchors { fill: parent; leftMargin: 7; rightMargin: 10 }
            spacing: 4

            Tile {
                Layout.preferredWidth: 46; Layout.preferredHeight: 38
                on: Desk.startOpen
                onClicked: Desk.startOpen = !Desk.startOpen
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
                        color: task.front ? Theme.ink : "#86868b"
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

            Tile {
                id: vol
                readonly property var audio: Pipewire.defaultAudioSink?.audio ?? null
                visible: audio !== null
                Layout.preferredWidth: volRow.implicitWidth + 18; Layout.preferredHeight: 38
                onClicked: if (audio) audio.muted = !audio.muted
                mouse.onWheel: w => { if (audio) audio.volume = Math.max(0, Math.min(1, audio.volume + (w.angleDelta.y > 0 ? 0.05 : -0.05))) }
                PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
                Row {
                    id: volRow
                    anchors.centerIn: parent; spacing: 6
                    Image { width: 19; height: 19; sourceSize: Qt.size(38, 38); source: Theme.asset(vol.audio?.muted ? "mute.svg" : "volume.svg") }
                    Label { text: Math.round((vol.audio?.volume ?? 0) * 100) + "%"; height: 19 }
                }
            }

            Row {
                id: power
                readonly property var bat: UPower.displayDevice
                visible: bat?.ready && bat.isLaptopBattery
                Layout.leftMargin: 6; Layout.rightMargin: 6; spacing: 7
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 26; height: 14; radius: 5; color: "transparent"; border { width: 1.5; color: Theme.ink }
                    Rectangle { x: 3; y: 3; height: 8; radius: 2.5; width: Math.max(3, 20 * (power.bat?.percentage ?? 0)); color: Theme.ink }
                }
                Label { visible: Desk.prefs.batteryPercent; anchors.verticalCenter: parent.verticalCenter; text: Math.round((power.bat?.percentage ?? 0) * 100) + "%" }
            }

            Column {
                id: clockCol
                Layout.leftMargin: 6
                readonly property var p: Desk.prefs
                readonly property string fmt: {
                    const f = p.clock === "24" ? "HH:mm" : p.clock === "12" ? "h:mm AP" : Qt.locale().timeFormat(Locale.ShortFormat)
                    return p.clockSeconds ? f.replace("mm", "mm:ss") : f
                }
                SystemClock { id: clock; precision: clockCol.p.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes }
                Label {
                    anchors.right: parent.right; text: Qt.locale().toString(clock.date, parent.fmt); font.weight: Font.DemiBold
                    // the clock opens Date and time
                    MouseArea { anchors { fill: parent; leftMargin: -40; bottomMargin: clockCol.p.clockDate ? -18 : 0 } cursorShape: Qt.PointingHandCursor; onClicked: Desk.openSettings("PageTime") }
                }
                Label { visible: parent.p.clockDate; anchors.right: parent.right; text: Qt.locale().toString(clock.date, "ddd d MMM"); color: Theme.muted; font.pixelSize: 12 }
            }
        }
    }

    TaskMenu { id: menu; panel: bar }
}
