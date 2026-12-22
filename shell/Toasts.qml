import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import QtQuick

PanelWindow {
    id: root
    WlrLayershell.namespace: "lode-toasts"
    WlrLayershell.layer: WlrLayer.Overlay
    anchors { right: true; bottom: true }
    margins { right: 8; bottom: 8 }
    implicitWidth: 360
    implicitHeight: Math.max(1, col.implicitHeight)
    exclusiveZone: 0
    color: "transparent"
    visible: server.trackedNotifications.values.length > 0

    NotificationServer {
        id: server
        bodySupported: true
        actionsSupported: true
        imageSupported: true
        // in Do not disturb only urgent ones show
        onNotification: n => n.tracked = !Desk.prefs.doNotDisturb || n.urgency === NotificationUrgency.Critical
    }

    Column {
        id: col
        width: parent.width
        spacing: 8
        Repeater {
            model: server.trackedNotifications
            Rectangle {
                id: toast
                required property var modelData
                property bool born: false
                Component.onCompleted: born = true
                width: col.width
                height: Math.max(64, body.implicitHeight + 28)
                radius: 20
                color: Theme.glass
                border { width: 1; color: "#30000000" }
                opacity: born ? 1 : 0
                transform: Translate { x: toast.born ? 0 : 40; Behavior on x { NumberAnimation { duration: Theme.slow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } } }
                Behavior on opacity { NumberAnimation { duration: Theme.slow } }
                Timer {
                    running: toast.modelData.urgency !== NotificationUrgency.Critical && !hover.containsMouse
                    interval: toast.modelData.expireTimeout > 0 ? toast.modelData.expireTimeout : Desk.prefs.notifySeconds * 1000   // apps give milliseconds
                    onTriggered: toast.modelData.expire()
                }
                MouseArea { id: hover; anchors.fill: parent; hoverEnabled: true; onClicked: toast.modelData.dismiss() }
                AppIcon { id: ico; x: 16; y: 16; width: 32; height: 32; icon: toast.modelData.image || toast.modelData.appIcon || (Desk.entryFor(toast.modelData.desktopEntry || toast.modelData.appName)?.icon ?? ""); name: toast.modelData.appName || "!" }
                Column {
                    id: body
                    anchors { left: ico.right; leftMargin: 12; right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    spacing: 3
                    Label { width: parent.width; text: toast.modelData.summary; font.weight: Font.DemiBold; font.pixelSize: 15 }
                    Label { width: parent.width; visible: text !== ""; text: toast.modelData.body; color: Theme.muted; wrapMode: Text.Wrap; maximumLineCount: 4 }
                    Row {
                        spacing: 6; topPadding: 6
                        visible: toast.modelData.actions.length > 0
                        Repeater {
                            model: toast.modelData.actions
                            Tile {
                                required property var modelData
                                width: lab.implicitWidth + 26; height: 32; radius: 16; color: mouse.containsMouse ? "#3a3a3d" : Theme.ink
                                onClicked: modelData.invoke()
                                Label { id: lab; anchors.centerIn: parent; text: parent.parent.modelData.text; color: "white" }
                            }
                        }
                    }
                }
            }
        }
    }
}
