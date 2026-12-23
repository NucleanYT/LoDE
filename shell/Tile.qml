// A rounded button that lights up under the mouse and gives a little when pressed.
import QtQuick
Rectangle {
    id: tile
    property bool on: false
    property bool calm: false       // for the taskbar: gives less, and no swing
    property alias mouse: area
    default property alias content: inner.data
    signal clicked(var event)
    radius: 13
    color: on ? Theme.tone("#dcdce1") : area.containsMouse ? Theme.hover : Theme.clear
    scale: press.value
    Spring { id: press; target: area.pressed ? (tile.calm ? 0.95 : 0.9) : 1; response: tile.calm ? 0.22 : 0.28; damping: tile.calm ? 1 : 0.58 }
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    Item { id: inner; anchors.fill: parent }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: e => tile.clicked(e)
    }
}
