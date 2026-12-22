// Notifications in the corner above the clock. They spring in from the right while the others move up to make room.
// When their time is up, you click them or the app takes them back, they slide out and the gap closes.
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import QtQuick

PanelWindow {
    id: root
    WlrLayershell.namespace: "lode-toasts"
    WlrLayershell.layer: WlrLayer.Overlay
    // the window is as tall as the screen, so it never has to change size during a movement; clicks go through the empty part
    anchors { right: true; bottom: true; top: true }
    margins { bottom: 8 }
    implicitWidth: 460
    mask: Region { item: col }
    exclusiveZone: 0
    color: "transparent"
    visible: rows.count > 0 && !Desk.quickOpen && !Desk.calendarOpen     // those panels cover this corner

    // What is on screen. Each row keeps its own copy of the text, so a notification can still fade out
    // after the app has taken it back and the notification itself is gone.
    ListModel { id: rows }
    property var live: ({})                 // row key -> the notification, while it is still open
    property int nextKey: 1

    function find(key: int): int {
        for (let i = 0; i < rows.count; i++) if (rows.get(i).key === key) return i
        return -1
    }
    function copy(key: int): void {
        const i = find(key), n = live[key]
        if (i < 0 || !n) return
        rows.set(i, { summary: n.summary, body: n.body, appName: n.appName,
                      icon: n.image || n.appIcon || (Desk.entryFor(n.desktopEntry || n.appName)?.icon ?? "") })
    }
    // the notification is closed (time up, clicked, or taken back by the app): slide its row out
    function leave(key: int): void {
        delete live[key]
        const i = find(key)
        if (i >= 0) rows.setProperty(i, "leaving", true)
    }

    NotificationServer {
        id: server
        bodySupported: true
        actionsSupported: true
        imageSupported: true
        onNotification: n => {
            // in Do not disturb only urgent ones show
            if (Desk.prefs.doNotDisturb && n.urgency !== NotificationUrgency.Critical) return
            n.tracked = true
            const key = root.nextKey++
            root.live[key] = n
            rows.append({ key: key, summary: "", body: "", appName: "", icon: "", leaving: false,
                          critical: n.urgency === NotificationUrgency.Critical,
                          ms: n.expireTimeout > 0 ? n.expireTimeout : Desk.prefs.notifySeconds * 1000 })   // apps give milliseconds
            root.copy(key)
            // a flood of notifications would cover the screen: past five, the oldest one makes room
            const up = []
            for (let i = 0; i < rows.count; i++) if (!rows.get(i).leaving && !rows.get(i).critical) up.push(rows.get(i).key)
            for (const k of up.slice(0, Math.max(0, up.length - 5))) root.live[k] ? root.live[k].expire() : root.leave(k)
            // an app can update a notification it already sent
            for (const s of ["summaryChanged", "bodyChanged", "imageChanged", "appIconChanged"]) n[s].connect(() => root.copy(key))
            n.closed.connect(() => root.leave(key))
        }
    }

    Column {
        id: col
        anchors { bottom: parent.bottom; right: parent.right; rightMargin: 8 }
        width: 380
        Repeater {
            model: rows
            Item {
                id: slot
                required property int index
                required property int key
                required property string summary
                required property string body
                required property string appName
                required property string icon
                required property bool leaving
                required property bool critical
                required property int ms
                readonly property var note: root.live[key] ?? null
                width: col.width
                // the slot keeps the toast's height plus the gap, and folds to nothing as the toast leaves
                height: (card.height + 8) * Math.max(0, fold.value)
                Spring { id: come; target: slot.leaving ? 0 : 1; from: 0; response: slot.leaving ? 0.34 : 0.5; damping: slot.leaving ? 1 : 0.76 }
                Spring {
                    id: fold
                    target: slot.leaving && come.value < 0.35 ? 0 : 1; from: 0
                    response: 0.42; damping: 0.92
                    onSettled: if (slot.leaving && target === 0) { const i = root.find(slot.key); if (i >= 0) rows.remove(i) }
                }

                Timer {
                    running: !slot.critical && !slot.leaving && !hover.containsMouse
                    interval: slot.ms
                    onTriggered: slot.note ? slot.note.expire() : root.leave(slot.key)
                }

                Rectangle {
                    id: card
                    // comes in from past the edge of the screen
                    x: (1 - come.value) * 420
                    opacity: Math.min(1, come.value * 1.6)
                    scale: 0.92 + 0.08 * Math.min(1, come.value)
                    width: slot.width
                    height: Math.max(72, body.implicitHeight + 30)
                    radius: 20
                    color: Theme.glass
                    border { width: 1; color: Theme.tone("#30000000") }

                    MouseArea {
                        id: hover
                        anchors.fill: parent; hoverEnabled: true; enabled: !slot.leaving
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const n = slot.note
                            const open = n?.actions.find(a => a.identifier === "default")
                            if (open) open.invoke()
                            if (n) n.dismiss(); else root.leave(slot.key)
                        }
                    }
                    AppIcon { id: ico; x: 16; y: 18; width: 32; height: 32; icon: slot.icon; name: slot.appName || "!" }
                    Column {
                        id: body
                        anchors { left: ico.right; leftMargin: 12; right: parent.right; rightMargin: 40; verticalCenter: parent.verticalCenter }
                        spacing: 3
                        Label { width: parent.width; visible: text !== ""; text: slot.appName; color: Theme.muted; font.pixelSize: 12 }
                        Label { width: parent.width; text: slot.summary; font.weight: Font.DemiBold; font.pixelSize: 15 }
                        Label { width: parent.width; visible: text !== ""; text: slot.body; color: Theme.muted; wrapMode: Text.Wrap; maximumLineCount: 4; textFormat: Text.PlainText }
                        Row {
                            spacing: 6; topPadding: 6
                            readonly property var acts: (slot.note?.actions ?? []).filter(a => a.identifier !== "default")
                            visible: acts.length > 0
                            Repeater {
                                model: parent.acts
                                Tile {
                                    id: act
                                    required property var modelData
                                    width: lab.implicitWidth + 26; height: 32; radius: 16; color: mouse.containsMouse ? Theme.tone("#3a3a3d") : Theme.ink
                                    onClicked: { modelData.invoke(); slot.note?.dismiss() }
                                    Label { id: lab; anchors.centerIn: parent; text: act.modelData.text; color: Theme.tone("white") }
                                }
                            }
                        }
                    }
                    // close button, shown under the mouse
                    Tile {
                        anchors { right: parent.right; top: parent.top; margins: 10 }
                        width: 26; height: 26; radius: 13
                        opacity: hover.containsMouse || mouse.containsMouse ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
                        onClicked: slot.note ? slot.note.dismiss() : root.leave(slot.key)
                        Label { anchors.centerIn: parent; text: "✕"; font.pixelSize: 12; color: Theme.muted }
                    }
                }
            }
        }
    }
}
