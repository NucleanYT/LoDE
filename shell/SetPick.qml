// A setting with many choices: shows the current one, opens into a list to pick from.
import QtQuick
import QtQuick.Layouts
ColumnLayout {
    id: pick
    property string text
    property string hint: ""
    property var options: []        // [value, label]
    property var value
    property string none: "Choose"
    property bool searchable: options.length > 12
    property bool open: false
    property bool line: true
    signal picked(var value)
    // closing the list takes its buttons away (at once when animations are off), so the list does this and not the button
    function choose(v: var): void { open = false; filter.text = ""; picked(v) }
    readonly property string current: (options.find(o => o[0] === value) ?? [null, none])[1]
    readonly property var shown: {
        const w = filter.text.toLowerCase()
        return options.filter(o => !w || String(o[1]).toLowerCase().includes(w)).slice(0, 80)
    }
    Layout.fillWidth: true
    spacing: 0
    SetRow {
        text: pick.text; hint: pick.hint; line: false
        Rectangle {
            implicitWidth: Math.min(260, cur.implicitWidth + 44); implicitHeight: 34; radius: 17
            color: m.containsMouse || pick.open ? Theme.tone("#e8e8ed") : Theme.tone("#f0f0f3")
            opacity: pick.enabled ? 1 : 0.45
            Behavior on color { ColorAnimation { duration: Theme.fast } }
            Label { id: cur; x: 14; width: parent.width - 40; anchors.verticalCenter: parent.verticalCenter; text: pick.current; font.pixelSize: 13; font.weight: Font.DemiBold }
            Label { anchors { right: parent.right; rightMargin: 13; verticalCenter: parent.verticalCenter } text: "⌄"; font.pixelSize: 15; rotation: pick.open ? 180 : 0; Behavior on rotation { NumberAnimation { duration: Theme.fast } } }
            MouseArea { id: m; anchors.fill: parent; enabled: pick.enabled; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { pick.open = !pick.open; if (pick.open && pick.searchable) filter.grab() } }
        }
    }
    // the list unfolds and folds
    Item {
        Layout.fillWidth: true
        visible: fold.value > 0.004
        implicitHeight: Math.max(0, inside.implicitHeight * fold.value)
        clip: true
        Spring { id: fold; target: pick.open ? 1 : 0; response: 0.38; damping: 0.9 }
        ColumnLayout {
            id: inside
            width: parent.width; spacing: 0
            opacity: Math.min(1, fold.value * 1.3 - 0.2)
            SetField { id: filter; visible: pick.searchable; Layout.fillWidth: true; Layout.leftMargin: 18; Layout.rightMargin: 18; Layout.topMargin: 2; Layout.bottomMargin: 10; placeholder: "Search" }
            Flow {
                Layout.fillWidth: true; Layout.leftMargin: 18; Layout.rightMargin: 18; Layout.topMargin: 2; Layout.bottomMargin: 14
                spacing: 8
                Repeater {
                    model: pick.open || fold.value > 0.004 ? pick.shown : []
                    SetButton {
                        required property var modelData
                        text: modelData[1]
                        strong: pick.value === modelData[0]
                        onClicked: pick.choose(modelData[0])
                    }
                }
            }
        }
    }
    Rectangle { visible: pick.line && !lastOne; Layout.fillWidth: true; Layout.leftMargin: 18; height: 1; color: Theme.tone("#ececf0")
        readonly property bool lastOne: {
            const c = pick.parent ? pick.parent.children : []
            for (let i = c.length - 1; i >= 0; i--) if (c[i].visible && c[i].implicitHeight > 0) return c[i] === pick
            return true
        }
    }
}
