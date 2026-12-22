// The calendar: click the clock (or press Win + N). It slides up out of the taskbar like Start and quick settings.
// Arrows or the mouse wheel change the month, the month's name opens a month picker, and clicking a day tells
// how far away it is. Names and the first day of the week follow the computer's language and region.
import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: root
    readonly property bool open: Desk.calendarOpen
    readonly property var loc: Qt.locale()
    readonly property int weekStart: Desk.prefs.weekStart === "monday" ? 1 : Desk.prefs.weekStart === "sunday" ? 0 : loc.firstDayOfWeek % 7
    WlrLayershell.namespace: "lode-calendar"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    screen: Desk.panelScreen ?? Quickshell.screens[0] ?? null
    exclusionMode: ExclusionMode.Ignore
    anchors { left: true; right: true; top: true; bottom: true }
    color: "transparent"
    property bool leaving: false
    Timer { id: leave; interval: 230; onTriggered: root.leaving = false }
    visible: open || leaving
    onOpenChanged: if (!open) { leaving = true; leave.restart() } else { goToday(false); card.forceActiveFocus() }

    Component.onCompleted: goToday(false)      // have this month laid out before the first opening

    // ---------- dates. Days are kept as whole numbers (days since 1970), so summer time can't shift them.
    SystemClock { id: clock; precision: Desk.prefs.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes }
    function num(y: int, m: int, d: int): int { return Math.round(Date.UTC(y, m, d) / 86400000) }
    function day(n: int): var { const u = new Date(n * 86400000); return new Date(u.getUTCFullYear(), u.getUTCMonth(), u.getUTCDate(), 12) }
    readonly property int today: num(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate())
    property int picked: today
    property int year: 2026
    property int month: 0                    // 0 to 11
    property bool picking: false             // the month picker is showing
    // the first square of the grid: the last "first day of the week" on or before the 1st
    readonly property int first: num(year, month, 1) - (day(num(year, month, 1)).getDay() - weekStart + 7) % 7

    function show(y: int, m: int): void {
        const dir = (y * 12 + m) - (year * 12 + month)
        if (dir === 0) return
        const t = y * 12 + m
        year = Math.floor(t / 12); month = ((t % 12) + 12) % 12
        slide.from = dir > 0 ? 28 : -28; turn.restart()
    }
    function step(by: int): void { picking ? show(year + by, month) : show(year, month + by) }
    function pick(n: int): void { picked = n; const d = day(n); show(d.getFullYear(), d.getMonth()) }
    function goToday(moving: bool): void {
        picking = false
        if (moving) { pick(today); return }
        const d = day(today); picked = today; year = d.getFullYear(); month = d.getMonth()
    }
    function away(n: int): string {
        const by = n - today
        return by === 0 ? "Today" : by === 1 ? "Tomorrow" : by === -1 ? "Yesterday" : by > 0 ? "In " + by + " days" : -by + " days ago"
    }

    component Arrow: Tile {
        property bool back
        width: 34; height: 34; radius: 12
        onClicked: root.step(back ? -1 : 1)
        Image { anchors.centerIn: parent; width: 18; height: 18; rotation: parent.parent.back ? 180 : 0; sourceSize: Qt.size(36, 36); source: Theme.asset("chevron.svg") }
    }

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: Desk.calendarOpen = false }

    Item {
        id: clip
        width: root.width; height: root.height - 60
        clip: true
        Rectangle {
            id: card
            readonly property int cell: 44
            width: cell * 7 + 32
            height: box.implicitHeight + 32
            x: root.width - width - 8
            // 0: under the taskbar, 1: open. Animating this and not y keeps the slide right even before the window knows its size.
            property real shown: root.open ? 1 : 0
            y: clip.height + 4 - shown * (height + 12)
            radius: 22
            color: Theme.glass
            border { width: 1; color: Theme.tone("#30000000") }
            Behavior on shown { NumberAnimation { duration: root.open ? 330 : 190; easing.type: root.open ? Easing.OutQuint : Easing.InCubic } }
            focus: root.open
            Keys.onPressed: e => {
                e.accepted = true
                if (e.key === Qt.Key_Escape) { if (root.picking) root.picking = false; else Desk.calendarOpen = false }
                else if (e.key === Qt.Key_Left) root.picking ? root.step(-1) : root.pick(root.picked - 1)
                else if (e.key === Qt.Key_Right) root.picking ? root.step(1) : root.pick(root.picked + 1)
                else if (e.key === Qt.Key_Up) root.picking ? root.step(-1) : root.pick(root.picked - 7)
                else if (e.key === Qt.Key_Down) root.picking ? root.step(1) : root.pick(root.picked + 7)
                else if (e.key === Qt.Key_PageUp) root.step(-1)
                else if (e.key === Qt.Key_PageDown) root.step(1)
                else if (e.key === Qt.Key_Home) root.goToday(true)
                else e.accepted = false
            }
            // the wheel turns pages, one month per notch
            MouseArea {
                anchors.fill: parent
                property real turned: 0
                onWheel: w => {
                    turned += w.angleDelta.y
                    while (Math.abs(turned) >= 120) { root.step(turned > 0 ? -1 : 1); turned -= turned > 0 ? 120 : -120 }
                }
            }

            ColumnLayout {
                id: box
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
                spacing: 0

                // the day that is picked (today when it opens)
                Label {
                    Layout.fillWidth: true; Layout.leftMargin: 8
                    text: root.away(root.picked); color: Theme.muted; font.pixelSize: 13
                }
                Label {
                    Layout.fillWidth: true; Layout.leftMargin: 8; Layout.topMargin: 2
                    text: root.loc.toString(root.day(root.picked), "dddd d MMMM"); font.pixelSize: 21; font.weight: Font.Bold
                }
                Rectangle { Layout.fillWidth: true; Layout.topMargin: 14; Layout.bottomMargin: 8; implicitHeight: 1; color: Theme.tone("#18000000") }

                RowLayout {
                    Layout.fillWidth: true; spacing: 2
                    Tile {
                        Layout.preferredWidth: title.implicitWidth + 16; Layout.preferredHeight: 34; radius: 12
                        onClicked: root.picking = !root.picking
                        Label {
                            id: title
                            anchors.centerIn: parent; font.weight: Font.DemiBold; font.pixelSize: 15
                            text: root.picking ? root.year : root.loc.standaloneMonthName(root.month) + " " + root.year
                        }
                    }
                    Item { Layout.fillWidth: true }
                    Tile {
                        readonly property var now: root.day(root.today)
                        visible: root.picking || root.picked !== root.today || root.year !== now.getFullYear() || root.month !== now.getMonth()
                        Layout.preferredWidth: tl.implicitWidth + 20; Layout.preferredHeight: 34; radius: 12
                        onClicked: root.goToday(true)
                        Label { id: tl; anchors.centerIn: parent; text: "Today"; font.pixelSize: 13; font.weight: Font.DemiBold }
                    }
                    Arrow { back: true }
                    Arrow {}
                }

                Item {
                    Layout.fillWidth: true; Layout.topMargin: 4
                    implicitHeight: 28 + card.cell * 6
                    clip: true
                    Item {
                        id: page
                        width: parent.width; height: parent.height
                        ParallelAnimation {
                            id: turn
                            NumberAnimation { id: slide; target: page; property: "x"; to: 0; duration: 240; easing.type: Easing.OutCubic }
                            NumberAnimation { target: page; property: "opacity"; from: 0; to: 1; duration: 200 }
                        }

                        // ---------- the days
                        Item {
                            anchors.fill: parent
                            opacity: root.picking ? 0 : 1; visible: opacity > 0
                            Behavior on opacity { NumberAnimation { duration: Theme.fast } }
                            Row {
                                Repeater {
                                    model: 7
                                    Label {
                                        required property int index
                                        width: card.cell; height: 28; horizontalAlignment: Text.AlignHCenter
                                        text: root.loc.standaloneDayName((root.weekStart + index) % 7, Locale.ShortFormat)
                                        color: Theme.muted; font.pixelSize: 12
                                    }
                                }
                            }
                            Grid {
                                y: 28; columns: 7
                                Repeater {
                                    model: 42
                                    Item {
                                        id: sq
                                        required property int index
                                        readonly property int n: root.first + index
                                        readonly property var date: root.day(n)
                                        readonly property bool isToday: n === root.today
                                        width: card.cell; height: card.cell
                                        Rectangle {
                                            anchors.centerIn: parent; width: 38; height: 38; radius: 13
                                            color: sq.isToday ? Theme.ink : area.containsMouse ? Theme.hover : Theme.clear
                                            border { width: sq.n === root.picked && !sq.isToday ? 2 : 0; color: Theme.ink }
                                            scale: area.pressed ? 0.92 : 1
                                            Behavior on scale { NumberAnimation { duration: Theme.fast } }
                                            Label {
                                                anchors.centerIn: parent; text: sq.date.getDate()
                                                color: sq.isToday ? Theme.tone("white") : sq.date.getMonth() === root.month ? Theme.ink : Theme.muted
                                                opacity: sq.isToday || sq.date.getMonth() === root.month ? 1 : 0.6
                                                font.weight: sq.isToday ? Font.Bold : Font.Normal
                                            }
                                        }
                                        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.pick(sq.n) }
                                    }
                                }
                            }
                        }

                        // ---------- the month picker
                        Grid {
                            id: months
                            anchors.fill: parent
                            columns: 3
                            opacity: root.picking ? 1 : 0; visible: opacity > 0
                            Behavior on opacity { NumberAnimation { duration: Theme.fast } }
                            Repeater {
                                model: 12
                                Item {
                                    id: mo
                                    required property int index
                                    readonly property bool isNow: { const d = root.day(root.today); return d.getFullYear() === root.year && d.getMonth() === index }
                                    width: months.width / 3; height: months.height / 4
                                    Rectangle {
                                        anchors { fill: parent; margins: 5 }
                                        radius: 16
                                        color: mo.isNow ? Theme.ink : mArea.containsMouse ? Theme.hover : Theme.clear
                                        border { width: mo.index === root.month && !mo.isNow ? 2 : 0; color: Theme.ink }
                                        Label { anchors.centerIn: parent; text: root.loc.standaloneMonthName(mo.index, Locale.ShortFormat); color: mo.isNow ? Theme.tone("white") : Theme.ink; font.weight: mo.isNow ? Font.Bold : Font.Normal }
                                    }
                                    MouseArea { id: mArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { root.show(root.year, mo.index); root.picking = false } }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
