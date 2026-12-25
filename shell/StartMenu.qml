// Start: a light glass panel above the Start button, like the taskbar. Type to search, arrow keys to move, Enter to open.
import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: root
    readonly property bool open: Desk.startOpen
    property bool shown: false          // true from opening until the panel has faded out
    property string confirm: ""
    property bool resizing: false
    WlrLayershell.namespace: "lode-start"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    screen: Desk.panelScreen ?? Quickshell.screens[0] ?? null
    exclusionMode: ExclusionMode.Ignore
    anchors { left: true; right: true; top: true; bottom: true }
    color: "transparent"
    // stays on screen until Start has slid away
    Spring { id: glideIn; target: root.open ? 1 : 0; response: root.open ? 0.48 : 0.3; damping: root.open ? 0.82 : 1 }
    visible: open || glideIn.value > 0.004
    onVisibleChanged: if (!visible) shown = false

    onOpenChanged: if (open) { search.text = ""; current = 0; view.contentY = 0; confirm = ""; shown = true; search.forceActiveFocus() }

    // ---------- apps ----------
    readonly property var words: search.text.toLowerCase().split(/\s+/).filter(w => w)
    readonly property bool searching: words.length > 0
    // helper entries that come with other apps and only clutter the menu
    readonly property var clutter: ["foot-server", "footclient", "avahi-discover", "bssh", "bvnc", "qv4l2", "qvidcap", "lstopo",
        "org.quickshell", "cmake-gui", "electron", "jconsole-java-openjdk", "jshell-java-openjdk", "nm-connection-editor", "uuctl", "xgps", "xgpsspeed"]
    readonly property var all: [...DesktopEntries.applications.values]
        .filter(a => !a.noDisplay && !clutter.includes(a.id) && !/^(org\.freedesktop\.|electron\d)/.test(a.id))
        .sort((a, b) => a.name.localeCompare(b.name))
    readonly property var pinned: Desk.pinned.map(id => all.find(a => a.id === id)).filter(a => a)

    // apps sorted into groups by their category, in this order
    readonly property var groups: [
        ["Internet", ["WebBrowser", "Email", "Chat", "InstantMessaging", "Network"]],
        ["Games", ["Game"]],
        ["Music and video", ["AudioVideo", "Audio", "Video", "Player", "Recorder"]],
        ["Graphics", ["Graphics", "2DGraphics", "3DGraphics", "Photography", "RasterGraphics", "VectorGraphics"]],
        ["Office", ["Office", "WordProcessor", "Spreadsheet", "Presentation"]],
        ["Development", ["Development", "IDE"]],
        ["Tools", ["Utility", "Accessories", "FileManager", "TextEditor", "Calculator"]],
        ["System", ["System", "Settings", "Monitor", "TerminalEmulator", "PackageManager"]]
    ]
    function groupOf(a: var): string {
        if (/(^|\s)wine\s/.test(a.execString ?? "")) return "Windows apps"        // made by a Windows installer, through Wine
        const c = a.categories ?? []
        const g = groups.find(g => g[1].some(k => c.includes(k)))
        return g ? g[0] : "Other"
    }
    readonly property var results: {
        if (!searching) return []
        const score = a => { const n = a.name.toLowerCase(); return n.startsWith(words[0]) ? 0 : n.includes(words[0]) ? 1 : 2 }
        return all.filter(a => {
            const text = [a.name, a.genericName, a.comment, a.keywords.join(" ")].join(" ").toLowerCase()
            return words.every(w => text.includes(w))
        }).sort((a, b) => score(a) - score(b) || a.name.localeCompare(b.name))
    }
    // what is on screen: a list of [heading, apps]
    readonly property var sections: {
        if (searching) return [["", results]]
        const out = pinned.length ? [["Pinned", pinned]] : []
        for (const name of [...groups.map(g => g[0]), "Windows apps", "Other"]) {
            const apps = all.filter(a => groupOf(a) === name)
            if (apps.length) out.push([name, apps])
        }
        return out
    }
    readonly property var tiles: sections.reduce((t, s) => t.concat(s[1]), [])
    property int current: 0
    function launch(entry: var): void { if (entry) { Desk.startOpen = false; Desk.launch(entry) } }

    // ---------- moving with the arrow keys ----------
    readonly property int cols: Math.max(3, Math.floor((card.width - 28) / 72))
    readonly property real cellW: Math.floor((card.width - 28) / cols)
    readonly property int cellH: 84
    readonly property int headH: 38
    readonly property var rows: {       // each line of tiles: [y, heading above it?, tile numbers]
        const out = []
        let at = 0, y = 0
        for (const s of sections) {
            if (s[0]) y += headH
            for (let i = 0; i < s[1].length; i += cols) {
                out.push([y, i === 0 && s[0] !== "", Array.from({ length: Math.min(cols, s[1].length - i) }, (_, k) => at + i + k)])
                y += cellH
            }
            at += s[1].length
        }
        return out
    }
    readonly property real contentH: rows.length ? rows[rows.length - 1][0] + cellH : searching ? 36 : 0     // 36: room for "No apps match"
    function step(line: int): void {
        const r = rows.findIndex(x => x[2].includes(current)), to = rows[r + line]
        if (to) go(to[2][Math.min(rows[r][2].indexOf(current), to[2].length - 1)])
    }
    function go(i: int): void {
        if (i < 0 || i >= tiles.length) return
        current = i
        const row = rows.find(x => x[2].includes(i))
        const top = row[1] ? row[0] - headH : row[0]
        glide.to = Math.max(0, Math.min(view.contentHeight - view.height, top < view.contentY ? top : Math.max(view.contentY, row[0] + cellH - view.height)))
        if (glide.to !== view.contentY) glide.restart()
    }

    component Head: Label { height: root.headH; leftPadding: 8; topPadding: 12; color: Theme.muted; font.pixelSize: 12; font.weight: Font.DemiBold; verticalAlignment: Text.AlignTop }

    component AppTile: Item {
        id: cell
        required property var modelData
        required property int index
        property int offset: 0
        readonly property int place: offset + index
        readonly property bool picked: root.current === place
        width: root.cellW; height: root.cellH
        // on opening, the tiles come up one after the other
        property bool called: false
        Component.onCompleted: if (root.searching) { called = true; rise.jump(1) }      // results are there at once while you type
        Timer { running: root.shown; interval: 40 + Math.min(cell.place, 24) * 12; onTriggered: cell.called = true }
        Connections { target: root; function onShownChanged() { if (!root.shown) cell.called = false } }
        readonly property real come: rise.value
        Spring { id: rise; target: cell.called ? 1 : 0; response: 0.44; damping: 0.74 }
        // a tile fades as it slides out of view, so rows never look cut off
        readonly property real lineY: (parent && parent.parent ? parent.parent.y + parent.y : 0) + y - view.contentY
        readonly property real inView: Math.max(0, Math.min(1, (view.height - lineY) / height, (lineY + height) / height))
        opacity: Math.min(1, come) * inView * inView
        transform: Translate { y: (1 - cell.come) * 18 }

        Rectangle {
            anchors { fill: parent; margins: 2 }
            radius: 14
            color: cell.picked ? Theme.tone("#dcdce1") : Theme.clear
            scale: 0.94 + 0.06 * push.value
            Behavior on color { ColorAnimation { duration: Theme.fast } }
        }
        // the icon lifts under the pointer and gives when pressed
        Spring { id: lift; target: cell.picked ? 1 : 0; response: 0.32; damping: 0.6 }
        Spring { id: push; target: area.pressed ? 0 : 1; response: 0.28; damping: 0.55 }
        AppIcon { id: ico; anchors.horizontalCenter: parent.horizontalCenter; y: 12 - 1.5 * lift.value; width: 34; height: 34; scale: (0.8 + 0.2 * Math.min(1.1, cell.come)) * (1 + 0.1 * lift.value) * (0.86 + 0.14 * push.value); icon: cell.modelData.icon; name: cell.modelData.name }
        Label {
            anchors { top: ico.bottom; topMargin: 8; left: parent.left; right: parent.right; leftMargin: 6; rightMargin: 6 }
            horizontalAlignment: Text.AlignHCenter
            text: cell.modelData.name; font.pixelSize: 12
        }
        MouseArea {
            id: area
            anchors.fill: parent; hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPositionChanged: root.current = cell.place
            onClicked: e => e.button === Qt.RightButton ? Desk.togglePin(cell.modelData.id) : root.launch(cell.modelData)
        }
    }

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: Desk.startOpen = false }

    // Start slides up out of the taskbar; everything below the taskbar's top edge is cut off.
    // The panel never fades, so the blur behind it stays steady instead of popping in halfway.
    Item {
    id: clip
    width: root.width; height: root.height - 60
    clip: true

    Rectangle {
        id: card
        // the size you dragged it to, or the normal size
        readonly property int minW: 380
        readonly property int minH: 360
        width: Desk.prefs.startWidth > 0 ? Math.max(minW, Math.min(Desk.prefs.startWidth, root.width - 16)) : Math.min(468, root.width - 16)
        height: Desk.prefs.startHeight > 0 ? Math.max(minH, Math.min(Desk.prefs.startHeight, root.height - 84)) : Math.min(560, root.height - 84, 124 + root.contentH)
        x: !Desk.startCenter ? 8 : Math.round((root.width - width) / 2)
        // 0: under the taskbar, 1: open
        readonly property real slid: glideIn.value
        y: clip.height + 4 - slid * (height + 12)
        // it grows a little while it comes up, from where the Start button is
        transform: Scale { origin.x: Desk.startCenter ? card.width / 2 : 30; origin.y: card.height; xScale: 0.93 + 0.07 * Math.min(1, glideIn.value); yScale: xScale }
        radius: 22
        color: Theme.glass
        border { width: 1; color: Theme.tone("#30000000") }
        MouseArea { anchors.fill: parent; onClicked: root.confirm = "" }

        ColumnLayout {
            anchors { fill: parent; margins: 14 }
            spacing: 10

            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 42
                radius: 21; color: Theme.paper
                border { width: search.activeFocus ? 2 : 1; color: search.activeFocus ? Theme.ink : Theme.line }
                Image { x: 15; anchors.verticalCenter: parent.verticalCenter; width: 17; height: 17; sourceSize: Qt.size(34, 34); source: Theme.asset("search.svg") }
                TextInput {
                    id: search
                    anchors { fill: parent; leftMargin: 42; rightMargin: 16 }
                    verticalAlignment: TextInput.AlignVCenter
                    font { family: Theme.font; pixelSize: 15 }
                    color: Theme.ink; selectionColor: Theme.ink; selectedTextColor: Theme.tone("white"); clip: true; focus: true
                    onTextChanged: { root.current = 0; view.contentY = 0; root.confirm = "" }
                    Keys.onEscapePressed: text ? text = "" : Desk.startOpen = false
                    Keys.onUpPressed: root.step(-1)
                    Keys.onDownPressed: root.step(1)
                    Keys.onLeftPressed: root.go(root.current - 1)
                    Keys.onRightPressed: root.go(root.current + 1)
                    onAccepted: root.launch(root.tiles[root.current])
                    Label { visible: !search.text; anchors.fill: parent; text: "Search apps"; color: Theme.muted; font.pixelSize: 15 }
                }
            }

            Flickable {
                id: view
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true; boundsBehavior: Flickable.StopAtBounds
                contentHeight: body.height
                NumberAnimation { id: glide; target: view; property: "contentY"; duration: Theme.slow; easing.type: Easing.OutCubic }
                SmoothWheel { flick: view; step: 2 * root.cellH }
                Column {
                    id: body
                    width: view.width
                    Repeater {
                        model: root.sections
                        Column {
                            id: sec
                            required property var modelData
                            required property int index
                            readonly property int start: root.sections.slice(0, index).reduce((n, s) => n + s[1].length, 0)
                            width: body.width
                            Head { visible: sec.modelData[0] !== ""; text: sec.modelData[0] }
                            Flow { width: parent.width; Repeater { model: sec.modelData[1]; AppTile { offset: sec.start } } }
                        }
                    }
                }
                Label { visible: root.searching && !root.results.length; width: view.width; height: view.height; horizontalAlignment: Text.AlignHCenter; text: "No apps match that search"; color: Theme.muted; font.pixelSize: 14 }
            }

            RowLayout {
                Layout.fillWidth: true; Layout.leftMargin: 4; spacing: 4
                Rectangle {
                    Layout.preferredWidth: 28; Layout.preferredHeight: 28; radius: 14; color: Theme.ink
                    Label { anchors.centerIn: parent; color: Theme.tone("white"); text: (Quickshell.env("USER") ?? "?").charAt(0).toUpperCase(); font.weight: Font.Bold }
                }
                Label { Layout.leftMargin: 4; text: Quickshell.env("USER") ?? ""; font.weight: Font.DemiBold }
                Label { Layout.fillWidth: true; Layout.leftMargin: 10; text: "Right-click an app to pin it"; color: Theme.muted; font.pixelSize: 12; opacity: root.pinned.length < 3 && !root.confirm ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.fast } } }
                Repeater {
                    model: [["settings", "settings", "Settings"], ["lock", "lock", "Lock"], ["logout", "logout", "Log out?"], ["restart", "restart", "Restart?"], ["shutdown", "power", "Shut down?"]]
                    // the first click opens the button up into a question, the second one does it
                    Rectangle {
                        id: act
                        required property var modelData
                        readonly property bool asking: root.confirm === modelData[0]
                        visible: modelData[0] !== "lock" || Desk.canLock
                        Layout.preferredWidth: asking ? 50 + ask.implicitWidth : 38; Layout.preferredHeight: 36
                        radius: 13; clip: true
                        color: asking ? Theme.ink : actArea.containsMouse ? Theme.hover : Theme.clear
                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                        Behavior on Layout.preferredWidth { NumberAnimation { duration: Theme.slow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
                        Image { x: 9; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; sourceSize: Qt.size(40, 40); source: Theme.asset(act.modelData[1] + (act.asking ? "-light.svg" : ".svg")) }
                        Label { id: ask; x: 36; height: parent.height; text: act.modelData[2]; color: Theme.tone("white"); font.weight: Font.DemiBold; opacity: act.asking ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.fast } } }
                        MouseArea {
                            id: actArea
                            anchors.fill: parent; hoverEnabled: true
                            onClicked: {
                                const what = act.modelData[0]
                                if (what === "settings") { Desk.startOpen = false; Desk.openSettings() }
                                else if (what === "lock" || act.asking) { Desk.startOpen = false; Desk.power(what) }
                                else root.confirm = what
                            }
                        }
                    }
                }
            }
        }

        // ---------- resizing: drag the top edge, the side edge or the corner; double-click one to go back to the normal size
        component Grip: MouseArea {
            property int sideways: 0     // 1 = right edge, -1 = left edge
            property bool upwards: false
            property point from
            property size was
            hoverEnabled: true
            preventStealing: true
            cursorShape: sideways && upwards ? (sideways > 0 ? Qt.SizeBDiagCursor : Qt.SizeFDiagCursor) : sideways ? Qt.SizeHorCursor : Qt.SizeVerCursor
            onPressed: e => { from = mapToItem(null, e.x, e.y); was = Qt.size(card.width, card.height); root.resizing = true; root.confirm = "" }
            onPositionChanged: e => {
                if (!pressed) return
                const p = mapToItem(null, e.x, e.y)
                const grow = Desk.startCenter ? 2 : 1        // in the middle it grows on both sides
                if (sideways) Desk.prefs.startWidth = Math.round(Math.max(card.minW, Math.min(root.width - 16, was.width + sideways * (p.x - from.x) * grow)))
                if (upwards) Desk.prefs.startHeight = Math.round(Math.max(card.minH, Math.min(root.height - 84, was.height - (p.y - from.y))))
            }
            onReleased: { root.resizing = false; Desk.save() }
            onDoubleClicked: { Desk.prefs.startWidth = 0; Desk.prefs.startHeight = 0; Desk.save() }
        }
        Grip { upwards: true; x: 24; y: -5; width: card.width - 48; height: 12 }
        Grip { sideways: 1; x: card.width - 7; y: 24; width: 12; height: card.height - 48 }
        Grip { sideways: 1; upwards: true; x: card.width - 22; y: -5; width: 27; height: 27 }
        Grip { visible: Desk.startCenter; sideways: -1; x: -5; y: 24; width: 12; height: card.height - 48 }
        Grip { visible: Desk.startCenter; sideways: -1; upwards: true; x: -5; y: -5; width: 27; height: 27 }
        // a small handle at the top shows that Start can be resized
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter; y: 6
            width: 36; height: 4; radius: 2
            color: root.resizing ? Theme.muted : Theme.tone("#26000000")
            Behavior on color { ColorAnimation { duration: Theme.fast } }
        }
    }
    }
}
