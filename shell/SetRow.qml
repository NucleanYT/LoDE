// One setting: a name (and a hint below it) on the left, controls on the right.
import QtQuick
import QtQuick.Layouts
Item {
    id: row
    default property alias controls: box.data
    property string text
    property string hint: ""
    property string icon: ""     // an app's icon, from the icon theme
    property string glyph: ""    // or one of LoDE's own symbols: always visible, whatever the icon theme and dark mode
    property real glyphOpacity: 1
    property bool line: true     // the thin line under the row, left out under the last row of a group
    readonly property bool lastOne: {
        const c = parent ? parent.children : []
        for (let i = c.length - 1; i >= 0; i--) if (c[i].visible && c[i].implicitHeight > 0) return c[i] === row
        return true
    }
    Layout.fillWidth: true
    implicitHeight: Math.max(56, words.implicitHeight + 24)
    AppIcon { visible: row.icon !== ""; x: 18; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 28; icon: row.icon; name: row.text }
    Image {
        visible: row.glyph !== ""; x: 20; anchors.verticalCenter: parent.verticalCenter
        width: 24; height: 24; sourceSize: Qt.size(48, 48); opacity: row.glyphOpacity
        source: row.glyph ? Theme.asset(row.glyph + ".svg") : ""
    }
    ColumnLayout {
        id: words
        anchors { left: parent.left; leftMargin: row.icon || row.glyph ? 58 : 18; right: box.left; rightMargin: 16; verticalCenter: parent.verticalCenter }
        spacing: 2
        Label { text: row.text; Layout.fillWidth: true }
        Label { visible: text !== ""; text: row.hint; color: Theme.muted; font.pixelSize: 12; Layout.fillWidth: true; wrapMode: Text.Wrap; elide: Text.ElideNone }
    }
    RowLayout { id: box; spacing: 8; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } }
    Rectangle { visible: row.line && !row.lastOne; anchors { left: parent.left; leftMargin: 18; right: parent.right; bottom: parent.bottom } height: 1; color: Theme.tone("#ececf0") }
}
