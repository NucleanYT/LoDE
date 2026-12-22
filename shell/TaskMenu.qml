// Right-click menu for the taskbar.
import Quickshell
import QtQuick

PopupWindow {
    id: root
    required property var panel
    property var top: null
    property var entry: null
    property real at: 0
    property bool shown: false

    function openFor(item: var, window: var, app: var): void {
        top = window; entry = app
        at = item.mapToItem(null, item.width / 2, 0).x
        visible = true; shown = true
    }
    function run(action: var): void { visible = false; action() }

    readonly property var rows: [
        entry ? { t: top ? "New window" : "Open", f: () => Desk.launch(entry) } : null,
        entry ? { t: Desk.isPinned(entry.id) ? "Unpin from taskbar" : "Pin to taskbar", f: () => Desk.togglePin(entry.id) } : null,
        top ? { t: Desk.isMinimized(top) ? "Restore" : "Minimise", f: () => Desk.isMinimized(top) ? Desk.show(top) : Desk.minimize(top) } : null,
        top ? { t: top.maximized ? "Unmaximise" : "Maximise", f: () => { const w = top; Desk.show(w); w.maximized = !w.maximized } } : null,
        top ? { t: "Close window", f: () => top.close() } : null
    ].filter(r => r)

    anchor.window: panel
    anchor.rect { x: Math.max(0, Math.min(panel.width - width, at - width / 2)); y: -height - 10 }
    implicitWidth: 210
    implicitHeight: list.implicitHeight + 16
    color: "transparent"
    grabFocus: true
    onVisibleChanged: if (!visible) shown = false

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: Theme.glass
        border { width: 1; color: Theme.tone("#30000000") }
        opacity: root.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
        Column {
            id: list
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
            Repeater {
                model: root.rows
                Tile {
                    required property var modelData
                    width: list.width; height: 36
                    onClicked: root.run(modelData.f)
                    Label { anchors { fill: parent; leftMargin: 12; rightMargin: 12 } text: modelData.t }
                }
            }
        }
    }
}
