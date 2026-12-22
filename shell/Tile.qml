// A rounded button that lights up under the mouse.
import QtQuick
Rectangle {
    id: tile
    property bool on: false
    property alias mouse: area
    default property alias content: inner.data
    signal clicked(var event)
    radius: 13
    color: on ? Theme.tone("#dcdce1") : area.containsMouse ? Theme.hover : Theme.clear
    scale: area.pressed ? 0.95 : 1
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
    Item { id: inner; anchors.fill: parent }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: e => tile.clicked(e)
    }
}
