// A switch. The knob stretches while it is held and springs across.
import QtQuick
Rectangle {
    id: t
    property bool on
    signal flipped(bool value)
    implicitWidth: 46; implicitHeight: 28; radius: 14
    color: !enabled ? Theme.tone("#e5e5ea") : on ? Theme.ink : Theme.tone("#d2d2d7")
    Behavior on color { ColorAnimation { duration: 220 } }
    Rectangle {
        readonly property real room: t.width - width - 6
        x: 3 + room * Math.max(-0.04, Math.min(1.04, side.value)); y: 3
        width: 22 + 6 * hold.value; height: 22; radius: 11; color: Theme.tone("white")
        Spring { id: side; target: t.on ? 1 : 0; response: 0.34; damping: 0.78 }
        Spring { id: hold; target: area.pressed ? 1 : 0; response: 0.26; damping: 0.8 }
    }
    MouseArea { id: area; anchors.fill: parent; enabled: t.enabled; cursorShape: Qt.PointingHandCursor; onClicked: t.flipped(!t.on) }
}
