import Quickshell
import Quickshell.Wayland
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: bar
    WlrLayershell.namespace: "lode-bar"
    anchors { left: true; right: true; bottom: true }
    margins { left: 8; right: 8; bottom: 8 }
    implicitHeight: 52
    exclusiveZone: 52
    color: "transparent"

    readonly property bool panelHere: (Desk.panelScreen ?? Quickshell.screens[0]) === screen      // Start and the panels are on this screen

    // One row of buttons: pinned apps in their order, each with its windows, then the windows of all other apps.
    // A pinned app keeps its button when it opens, so the icon grows into the window's button instead of jumping.
    readonly property var windows: [...ToplevelManager.toplevels.values]
    readonly property var names: ({ list: [], next: 1 })      // [window, number]: a name for each window that stays the same
    function numberOf(w: var): int {
        const got = names.list.find(n => n[0] === w)
        if (got) return got[1]
        names.list = names.list.filter(n => n[0] && windows.includes(n[0])).concat([[w, names.next]])
        return names.next++
    }
    readonly property var buttons: {
        const ready = DesktopEntries.applications.values.length > 0
        const open = windows.map(w => ({ top: w, id: Desk.entryFor(w.appId)?.id ?? w.appId }))
        const out = [], used = []
        for (const pin of Desk.pinned) {
            const mine = open.filter(o => o.id === pin)
            if (mine.length) mine.forEach((o, i) => { used.push(o); out.push({ key: i ? "w" + numberOf(o.top) : "pin:" + pin, id: pin, top: o.top }) })
            else if (ready && DesktopEntries.byId(pin)) out.push({ key: "pin:" + pin, id: pin, top: null })
        }
        for (const o of open) if (!used.includes(o)) out.push({ key: "w" + numberOf(o.top), id: o.id, top: o.top })
        return out
    }
    property Item hovered: null         // the button under the mouse
    property Item frontTask: null       // the button of the window in front
    readonly property bool tight: !Desk.prefs.appNames || windows.length > Math.max(3, (width - 420) / 184)

    // where a window's button is on the screen, for windows that shrink into it or grow out of it
    function spotOf(top: var): var {
        for (const b of row.contentItem.children) if (b.win === top && !b.gone) { const p = b.mapToItem(null, b.width / 2, b.height / 2); return Qt.point(p.x + 8, screen.height - 60 + p.y) }
        return Qt.point(screen.width / 2, screen.height - 34)
    }
    Component.onCompleted: Desk.bars = [...Desk.bars, bar]
    Component.onDestruction: Desk.bars = Desk.bars.filter(b => b !== bar)

    Rectangle {
        // the taskbar fades in when the desktop starts
        width: parent.width; height: parent.height
        y: 14 * (1 - rise.value); opacity: rise.value
        Spring { id: rise; target: 1; from: 0; response: 0.6; damping: 1 }
        radius: 18
        color: Theme.glass
        border { width: 1; color: Theme.tone("#30000000") }

        RowLayout {
            anchors { fill: parent; leftMargin: 7; rightMargin: 10 }
            spacing: 4

            Tile {
                calm: true
                Layout.preferredWidth: 46; Layout.preferredHeight: 38
                on: Desk.startOpen && bar.panelHere
                onClicked: { Desk.panelScreen = bar.screen; Desk.startOpen = !Desk.startOpen }
                Image { anchors.centerIn: parent; width: Theme.lona ? 24 : 25; height: width; sourceSize: Qt.size(50, 50); source: Theme.asset(Theme.lona ? "lonaos.svg" : "logo-dark.svg") }
            }

            ListView {
                id: row
                Layout.fillWidth: true; Layout.preferredHeight: 44
                orientation: ListView.Horizontal; spacing: 4; interactive: false; cacheBuffer: 4000
                model: ScriptModel { values: bar.buttons; objectProp: "key" }
                move: Transition { NumberAnimation { property: "x"; duration: Theme.slow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
                displaced: Transition { NumberAnimation { property: "x"; duration: Theme.slow; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve } }
                // the highlights: under the mouse, and behind the window in front (that one carries the line along)
                Plate { parent: row.contentItem; over: bar.hovered; z: -2; color: Theme.hover }
                Plate {
                    parent: row.contentItem; over: bar.frontTask; color: Theme.tone("#d2d2d7")
                    Rectangle { anchors { bottom: parent.bottom; bottomMargin: 2; horizontalCenter: parent.horizontalCenter } width: Math.min(24, parent.width); height: 3; radius: 1.5; color: Theme.ink }
                }
                delegate: Item {
                    id: task
                    required property var modelData
                    readonly property var win: gone ? null : modelData?.top ?? null
                    readonly property string appId: modelData?.id ?? ""
                    readonly property var entry: DesktopEntries.applications.values.length ? DesktopEntries.byId(appId) ?? (win ? Desk.entryFor(win.appId) : null) : null
                    readonly property bool hiddenAway: !!win && Desk.isMinimized(win)
                    readonly property bool front: !!win && win.activated && !hiddenAway
                    onFrontChanged: if (front) bar.frontTask = task; else if (bar.frontTask === task) bar.frontTask = null
                    readonly property bool under: hit.containsMouse && !gone
                    onUnderChanged: if (under) bar.hovered = task; else if (bar.hovered === task) bar.hovered = null
                    property bool gone: false           // closed, and shrinking away
                    property string caption: ""         // kept while it shrinks
                    readonly property string captionNow: win ? win.title || entry?.name || win.appId : ""
                    onCaptionNowChanged: if (captionNow) caption = captionNow
                    readonly property bool wide: !!win && !bar.tight
                    height: 44
                    width: Math.max(0, size.value)
                    SpringPx { id: size; target: task.gone ? -4 : task.wide ? 176 : task.win ? 46 : 44; from: 0; response: 0.34; damping: 1 }
                    Spring { id: here; target: task.gone ? 0 : 1; from: 0; response: 0.34; damping: 1 }
                    ListView.onRemove: leaveAnim.start()
                    SequentialAnimation {
                        id: leaveAnim
                        PropertyAction { target: task; property: "ListView.delayRemove"; value: true }
                        PropertyAction { target: task; property: "gone"; value: true }
                        PauseAnimation { duration: Theme.motion ? 420 : 0 }
                        PropertyAction { target: task; property: "ListView.delayRemove"; value: false }
                    }

                    // while the app starts, a line runs to and fro under its icon, until the window is there (or for a few seconds, if none comes)
                    property bool waiting: false
                    onWinChanged: if (win) waiting = false
                    Timer { running: task.waiting; interval: 6000; onTriggered: task.waiting = false }
                    Connections {
                        target: Desk
                        function onLaunched(id) { if (id === task.appId && !task.gone && !task.win && Theme.motion) task.waiting = true }
                    }

                    Item {
                        anchors { fill: parent; topMargin: 3; bottomMargin: 3 }
                        clip: true
                        opacity: here.value
                        Label {
                            visible: opacity > 0.01
                            opacity: task.wide ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.fast } }
                            x: 45; width: 121; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: -1
                            text: task.caption
                            color: task.hiddenAway ? Theme.muted : Theme.ink
                        }
                        // open, but not in front: a short grey line
                        Rectangle {
                            anchors { bottom: parent.bottom; bottomMargin: 2; horizontalCenter: parent.horizontalCenter }
                            width: 12; height: 3; radius: 1.5; color: Theme.tone("#86868b")
                            opacity: task.win && !task.front ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.fast } }
                        }
                        // starting
                        Item {
                            anchors { bottom: parent.bottom; bottomMargin: 2; horizontalCenter: parent.horizontalCenter }
                            width: 26; height: 3
                            opacity: task.waiting ? 1 : 0; visible: opacity > 0.01
                            Behavior on opacity { NumberAnimation { duration: Theme.fast } }
                            Rectangle { anchors.fill: parent; radius: 1.5; color: Theme.ink; opacity: 0.14 }
                            Rectangle {
                                width: 10; height: 3; radius: 1.5; color: Theme.ink
                                SequentialAnimation on x {
                                    running: task.waiting; loops: Animation.Infinite
                                    NumberAnimation { from: 0; to: 16; duration: 520; easing.type: Easing.InOutSine }
                                    NumberAnimation { from: 16; to: 0; duration: 520; easing.type: Easing.InOutSine }
                                }
                            }
                        }
                    }
                    // the icon keeps its place; it only gives a little when pressed
                    AppIcon {
                        x: task.wide || size.value > 60 ? 10 : (task.width - width) / 2
                        y: 8
                        scale: push.value
                        icon: task.entry?.icon ?? task.win?.appId ?? task.appId; name: task.entry?.name ?? (task.caption || "?")
                        opacity: here.value * dim
                        property real dim: task.hiddenAway ? 0.55 : 1
                        Behavior on dim { NumberAnimation { duration: Theme.slow } }
                        Spring { id: push; target: hit.pressed ? 0.9 : 1; response: 0.22; damping: 1 }
                    }
                    MouseArea {
                        id: hit
                        anchors.fill: parent; hoverEnabled: true; enabled: !task.gone
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        onClicked: e => {
                            if (e.button === Qt.RightButton) menu.openFor(task, task.win, task.entry)
                            else if (!task.win) Desk.launch(task.entry)
                            else if (e.button === Qt.MiddleButton) task.win.close()
                            else Desk.toggle(task.win)
                        }
                    }
                }
            }


            Repeater {
                model: SystemTray.items
                Tile {
                    calm: true
                    id: trayTile
                    required property var modelData
                    Layout.preferredWidth: 34; Layout.preferredHeight: 38
                    onClicked: e => {
                        if (e.button === Qt.LeftButton && !modelData.onlyMenu) modelData.activate()
                        else if (e.button === Qt.MiddleButton) modelData.secondaryActivate()
                        else if (modelData.hasMenu) { const p = trayTile.mapToItem(null, 0, 0); modelData.display(bar, p.x, p.y) }
                    }
                    Image { anchors.centerIn: parent; width: 18; height: 18; sourceSize: Qt.size(36, 36); source: trayTile.modelData.icon }
                }
            }

            // Wi-Fi, sound and battery in one button; it opens quick settings. Scroll on it to change the volume.
            Tile {
                calm: true
                id: quick
                readonly property var audio: Pipewire.defaultAudioSink?.audio ?? null
                readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
                readonly property var bat: UPower.displayDevice
                Layout.preferredWidth: quickRow.implicitWidth + 22; Layout.preferredHeight: 38
                on: Desk.quickOpen && bar.panelHere
                onClicked: { Desk.panelScreen = bar.screen; Desk.quickOpen = !Desk.quickOpen }
                // 5% per wheel notch (120), in proportion for touchpads and smooth wheels
                mouse.onWheel: w => { if (audio && w.angleDelta.y) { audio.volume = Math.max(0, Math.min(1, audio.volume + w.angleDelta.y / 120 * 0.05)); audio.muted = false } }
                PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
                Row {
                    id: quickRow
                    anchors.centerIn: parent; spacing: 10
                    Image {
                        visible: quick.wifi !== null; anchors.verticalCenter: parent.verticalCenter
                        width: 18; height: 18; sourceSize: Qt.size(36, 36)
                        source: Theme.asset(Networking.wifiEnabled ? "wifi.svg" : "wifi-off.svg")
                        opacity: Networking.wifiEnabled && !quick.wifi?.networks.values.some(n => n.connected) ? 0.45 : 1
                    }
                    Image {
                        visible: quick.audio !== null; anchors.verticalCenter: parent.verticalCenter
                        width: 19; height: 19; sourceSize: Qt.size(38, 38); source: Theme.asset(quick.audio?.muted ? "mute.svg" : "volume.svg")
                    }
                    Row {
                        visible: quick.bat?.ready && quick.bat.isLaptopBattery
                        anchors.verticalCenter: parent.verticalCenter; spacing: 6
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 24; height: 13; radius: 4.5; color: "transparent"; border { width: 1.5; color: Theme.ink }
                            Rectangle { x: 3; y: 3; height: 7; radius: 2; width: Math.max(3, 18 * (quick.bat?.percentage ?? 0)); color: Theme.ink }
                        }
                        Label { visible: Desk.prefs.batteryPercent; anchors.verticalCenter: parent.verticalCenter; text: Math.round((quick.bat?.percentage ?? 0) * 100) + "%" }
                    }
                    // nothing to show (a desktop without Wi-Fi or sound yet): still a way in
                    Image {
                        visible: quick.wifi === null && quick.audio === null && !(quick.bat?.ready && quick.bat.isLaptopBattery)
                        anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; sourceSize: Qt.size(36, 36); source: Theme.asset("settings.svg")
                    }
                }
            }

            // the clock opens the calendar; right-click it for Date and time in Settings
            Tile {
                calm: true
                id: clockTile
                readonly property var p: Desk.prefs
                readonly property string fmt: {
                    const f = p.clock === "24" ? "HH:mm" : p.clock === "12" ? "h:mm AP" : Qt.locale().timeFormat(Locale.ShortFormat)
                    return p.clockSeconds ? f.replace("mm", "mm:ss") : f
                }
                Layout.preferredWidth: clockCol.implicitWidth + 20; Layout.preferredHeight: 40
                on: Desk.calendarOpen && bar.panelHere
                onClicked: e => { if (e.button === Qt.RightButton) Desk.openSettings("PageTime"); else { Desk.panelScreen = bar.screen; Desk.calendarOpen = !Desk.calendarOpen } }
                SystemClock { id: clock; precision: clockTile.p.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes }
                Column {
                    id: clockCol
                    anchors.centerIn: parent
                    Label { anchors.right: parent.right; text: Qt.locale().toString(clock.date, clockTile.fmt); font.weight: Font.DemiBold }
                    Label { visible: clockTile.p.clockDate; anchors.right: parent.right; text: Qt.locale().toString(clock.date, "ddd d MMM"); color: Theme.muted; font.pixelSize: 12 }
                }
            }
        }
    }

    TaskMenu { id: menu; panel: bar }
}
