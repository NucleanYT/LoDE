// A row of options with one picked. The white pill slides over to the one you click.
import QtQuick
import QtQuick.Layouts
Rectangle {
    id: ch
    property var options: []        // [value, label]
    property var value
    signal picked(var value)
    implicitWidth: opts.implicitWidth + 6; implicitHeight: 34; radius: 17; color: Theme.tone("#f0f0f3")
    opacity: enabled ? 1 : 0.45
    readonly property int at: options.findIndex(o => o[0] === value)
    readonly property Item spot: rep.count && at >= 0 ? rep.itemAt(at) : null
    Rectangle {
        visible: ch.spot !== null
        x: 3 + px.value; y: 3; width: pw.value; height: 28; radius: 14
        color: Theme.tone("white"); border { width: 1; color: Theme.tone("#dcdce1") }
        SpringPx { id: px; target: ch.spot?.x ?? 0; response: 0.36; damping: 0.8 }
        SpringPx { id: pw; target: ch.spot?.width ?? 0; response: 0.36; damping: 0.85 }
        // no sliding in when the page opens
        Timer { running: true; interval: 60; onTriggered: { px.jump(px.target); pw.jump(pw.target); ch.settledIn = true } }
        opacity: ch.settledIn ? 1 : 0
    }
    property bool settledIn: false
    RowLayout {
        id: opts; x: 3; anchors.verticalCenter: parent.verticalCenter; spacing: 0
        Repeater {
            id: rep
            model: ch.options
            Item {
                id: opt
                required property var modelData
                readonly property bool on: ch.value === modelData[0]
                implicitWidth: wide.implicitWidth + 26; implicitHeight: 28
                Label { id: t; anchors.centerIn: parent; text: opt.modelData[1]; font.pixelSize: 13; font.weight: opt.on ? Font.DemiBold : Font.Normal }
                Label { id: wide; visible: false; text: opt.modelData[1]; font.pixelSize: 13; font.weight: Font.DemiBold }     // the width stays the same when picked
                MouseArea { anchors.fill: parent; enabled: ch.enabled; cursorShape: Qt.PointingHandCursor; onClicked: ch.picked(opt.modelData[0]) }
            }
        }
    }
}
