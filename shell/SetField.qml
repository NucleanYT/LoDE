// A rounded text box.
import QtQuick
Rectangle {
    id: f
    property alias text: input.text
    property string placeholder: ""
    property bool secret: false
    signal accepted
    implicitWidth: 220; implicitHeight: 36; radius: 18
    color: Theme.tone("white")
    border { width: input.activeFocus ? 2 : 1; color: input.activeFocus ? Theme.ink : Theme.line }
    function grab(): void { input.forceActiveFocus() }
    TextInput {
        id: input
        anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
        verticalAlignment: TextInput.AlignVCenter; clip: true
        font { family: Theme.font; pixelSize: 14 }
        color: Theme.ink; selectionColor: Theme.ink; selectedTextColor: Theme.tone("white")
        echoMode: f.secret ? TextInput.Password : TextInput.Normal
        onAccepted: f.accepted()
        Label { visible: !input.text; anchors.fill: parent; text: f.placeholder; color: Theme.muted; font.pixelSize: 14 }
    }
}
