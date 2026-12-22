import QtQuick
Rectangle {
    id: t
    property bool on
    signal flipped(bool value)
    implicitWidth: 46; implicitHeight: 28; radius: 14
    color: !enabled ? Theme.tone("#e5e5ea") : on ? Theme.ink : Theme.tone("#d2d2d7")
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    Rectangle {
        x: t.on ? t.width - width - 3 : 3; y: 3; width: 22; height: 22; radius: 11; color: Theme.tone("white")
        Behavior on x { NumberAnimation { duration: Theme.slow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
    }
    MouseArea { anchors.fill: parent; enabled: t.enabled; cursorShape: Qt.PointingHandCursor; onClicked: t.flipped(!t.on) }
}
