import QtQuick
Rectangle {
    id: btn
    property string text
    property bool strong: false
    signal clicked
    implicitWidth: lbl.implicitWidth + 28; implicitHeight: 34; radius: 17
    opacity: enabled ? 1 : 0.4
    color: strong ? (m.pressed ? Theme.tone("#000000") : Theme.ink) : m.pressed ? Theme.hover : m.containsMouse ? Theme.tone("#e8e8ed") : Theme.tone("#f0f0f3")
    scale: press.value
    Spring { id: press; target: m.pressed ? 0.94 : 1; response: 0.26; damping: 0.55 }
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    Label { id: lbl; anchors.centerIn: parent; text: btn.text; color: btn.strong ? Theme.tone("white") : Theme.ink; font.weight: Font.DemiBold; font.pixelSize: 13 }
    MouseArea { id: m; anchors.fill: parent; enabled: btn.enabled; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: btn.clicked() }
}
