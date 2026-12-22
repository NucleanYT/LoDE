import QtQuick
Item {
    id: sl
    property real from: 0
    property real to: 1
    property real value
    signal moved(real value)
    signal done
    implicitWidth: 220; implicitHeight: 28
    opacity: enabled ? 1 : 0.45
    readonly property real t: Math.max(0, Math.min(1, (value - from) / (to - from)))
    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 6; radius: 3; color: Theme.tone("#dcdce1") }
    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: knob.x + knob.width / 2; height: 6; radius: 3; color: Theme.ink }
    Rectangle {
        id: knob
        x: (sl.width - width) * sl.t
        anchors.verticalCenter: parent.verticalCenter
        width: 22; height: 22; radius: 11; color: Theme.tone("white"); border { width: 1; color: Theme.tone("#c8c8cd") }
        scale: drag.pressed ? 1.12 : 1
        Behavior on scale { NumberAnimation { duration: Theme.fast } }
    }
    MouseArea {
        id: drag
        anchors.fill: parent; enabled: sl.enabled; cursorShape: Qt.PointingHandCursor; preventStealing: true
        function set(x: real): void { const t = Math.max(0, Math.min(1, (x - knob.width / 2) / (width - knob.width))); sl.moved(sl.from + t * (sl.to - sl.from)) }
        onPressed: e => set(e.x)
        onPositionChanged: e => { if (pressed) set(e.x) }
        onReleased: sl.done()
    }
}
