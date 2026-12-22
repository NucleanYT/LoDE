// A white rounded box of setting rows, with an optional heading above it.
import QtQuick
import QtQuick.Layouts
ColumnLayout {
    id: group
    default property alias content: inner.data
    property string heading: ""
    Layout.fillWidth: true
    Layout.topMargin: heading ? 10 : 0
    spacing: 8
    Label { visible: group.heading !== ""; Layout.leftMargin: 4; text: group.heading; font.weight: Font.DemiBold; font.pixelSize: 13; color: Theme.muted }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: inner.implicitHeight + 8
        radius: 18; color: Theme.tone("white"); border { width: 1; color: Theme.tone("#e0e0e5") }
        ColumnLayout { id: inner; x: 0; y: 4; width: parent.width; spacing: 0 }
    }
}
