// A row of options with one picked.
import QtQuick
import QtQuick.Layouts
Rectangle {
    id: ch
    property var options: []        // [value, label]
    property var value
    signal picked(var value)
    implicitWidth: opts.implicitWidth + 6; implicitHeight: 34; radius: 17; color: Theme.tone("#f0f0f3")
    opacity: enabled ? 1 : 0.45
    RowLayout {
        id: opts; anchors.centerIn: parent; spacing: 0
        Repeater {
            model: ch.options
            Rectangle {
                id: opt
                required property var modelData
                readonly property bool on: ch.value === modelData[0]
                implicitWidth: t.implicitWidth + 26; implicitHeight: 28; radius: 14
                color: on ? Theme.tone("white") : Theme.tone("#00ffffff")
                border { width: on ? 1 : 0; color: Theme.tone("#dcdce1") }
                Behavior on color { ColorAnimation { duration: Theme.fast } }
                Label { id: t; anchors.centerIn: parent; text: opt.modelData[1]; font.pixelSize: 13; font.weight: opt.on ? Font.DemiBold : Font.Normal }
                MouseArea { anchors.fill: parent; enabled: ch.enabled; cursorShape: Qt.PointingHandCursor; onClicked: ch.picked(opt.modelData[0]) }
            }
        }
    }
}
