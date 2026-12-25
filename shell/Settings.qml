//@ pragma UseQApplication
//@ pragma AppId lode-settings
// LoDE Settings: its own window. Each page is its own file, so one page that can't load never breaks the others.
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

ShellRoot {
    id: app
    // LODE_SETTINGS_PAGE=PageTime opens Settings on that page
    property int page: Math.max(0, pages.findIndex(p => p[0] === (Quickshell.env("LODE_SETTINGS_PAGE") ?? "")))
    // file, name, symbol (in assets), words to find it by
    readonly property var pages: [
        ["PageGeneral", "General", "settings", "general computer name hostname language locale shortcuts keys reset folder"],
        ["PageWifi", "Wi-Fi", "wifi", "wifi wireless internet network password connect"],
        ["PageBluetooth", "Bluetooth", "bluetooth", "bluetooth headphones earbuds pair speaker controller"],
        ["PageDisplay", "Display", "display", "screen monitor resolution refresh rate hz scale size night light brightness arrange"],
        ["PageSound", "Sound", "volume", "volume speakers headphones microphone mic input output mute apps mixer"],
        ["PagePersonalize", "Personalize", "picture", "wallpaper background dark mode theme corners round gaps blur animations shadows"],
        ["PageTaskbar", "Start and taskbar", "taskbar", "start menu taskbar dark mode black pinned pin clock seconds date battery percentage app names size"],
        ["PageNotifications", "Notifications", "bell", "notifications do not disturb popups alerts"],
        ["PagePower", "Power and battery", "battery", "power battery sleep screen off turn off timeout performance saver profile"],
        ["PageIcons", "Icons", "shapes", "icons icon theme app icons colloid papirus look style gnome-look download"],
        ["PagePointer", "Mouse pointer", "pointer", "mouse pointer cursor cursors arrow theme size gnome-look download style"],
        ["PageKeyboard", "Keyboard and mouse", "keyboard", "keyboard layout language greek repeat num lock mouse pointer speed scroll touchpad tap left-handed focus light backlight glow brightness illumination"],
        ["PageApps", "Apps", "grid", "apps startup autostart login default browser files terminal editor pictures video music pdf"],
        ["PageTime", "Date and time", "clock", "date time timezone time zone clock 24-hour 12-hour automatic calendar week monday sunday"],
        ["PageWindows", "Windows apps", "window", "windows apps programs exe msi wine games uninstall remove drive c"],        // on LonaOS
        ["PageDesktops", "Second desktop", "tiles", "second desktop environment kde plasma gnome cinnamon xfce login screen"],        // on LonaOS
        ["PageUpdates", "Updates", "update", "updates update upgrade pacman yay aur packages new version lode github"],
        ["PageAbout", "About", "info", "about version computer name processor cpu memory ram graphics gpu disk system"]
    ].filter(p => !["PageDesktops", "PageWindows"].includes(p[0]) || Theme.lona)
    readonly property var found: {
        const w = search.text.toLowerCase().split(/\s+/).filter(x => x)
        const hits = pages.map((p, i) => i).filter(i => w.every(x => (pages[i][1] + " " + pages[i][3]).toLowerCase().includes(x)))
        // pages whose name matches come first
        const named = i => w.every(x => pages[i][1].toLowerCase().includes(x)) ? 0 : 1
        return hits.sort((a, b) => named(a) - named(b) || a - b)
    }
    function go(i: int): void { page = i; scroll.contentY = 0 }

    // finish saving before quitting
    Connections { target: Quickshell; function onLastWindowClosed() { pageLoader.active = false; Desk.flushNow(); SetHub.flushNow(); quitSoon.start() } }
    Timer { id: quitSoon; interval: 400; onTriggered: Qt.quit() }
    // tools/lode-settings.sh calls this when Settings is open already
    IpcHandler {
        target: "settings"
        function open(name: string): void {
            const i = app.pages.findIndex(p => p[0] === name)
            if (i >= 0) { search.text = ""; app.go(i) }
            const me = ToplevelManager.toplevels.values.find(t => t.appId === "lode-settings")
            if (me) Desk.show(me)
        }
    }
    property bool justSaved: false
    Connections { target: Desk; function onSaved() { app.justSaved = true; savedFade.restart() } }
    Timer { id: savedFade; interval: 1600; onTriggered: app.justSaved = false }

    FloatingWindow {
        id: win
        title: "Settings"
        // fits on small or scaled screens too
        readonly property var scr: Quickshell.screens[0]
        implicitWidth: Math.min(980, (scr?.width ?? 1280) - 60); implicitHeight: Math.min(700, (scr?.height ?? 800) - 90)
        minimumSize: Qt.size(640, 420)
        color: Theme.tone("#f5f5f7")

        // ---------- side list ----------
        Rectangle {
            id: side
            width: 260; height: parent.height; color: Theme.tone("#ececf0")
            ColumnLayout {
                anchors { fill: parent; margins: 14; topMargin: 20; bottomMargin: 44 }
                spacing: 3
                RowLayout {
                    Layout.leftMargin: 8; Layout.bottomMargin: 12; spacing: 10
                    Image { sourceSize: Qt.size(60, 60); source: Theme.asset("logo-dark.svg"); Layout.preferredWidth: 30; Layout.preferredHeight: 30 }
                    Label { text: "Settings"; font.pixelSize: 18; font.weight: Font.Bold }
                }
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredHeight: 38; Layout.bottomMargin: 8
                    radius: 19; color: Theme.tone("white"); border { width: search.activeFocus ? 2 : 1; color: search.activeFocus ? Theme.ink : Theme.tone("#d8d8dd") }
                    Image { x: 13; anchors.verticalCenter: parent.verticalCenter; width: 15; height: 15; sourceSize: Qt.size(30, 30); source: Theme.asset("search.svg") }
                    TextInput {
                        id: search
                        anchors { fill: parent; leftMargin: 36; rightMargin: 12 }
                        verticalAlignment: TextInput.AlignVCenter; clip: true
                        font { family: Theme.font; pixelSize: 14 }
                        color: Theme.ink; selectionColor: Theme.ink; selectedTextColor: Theme.tone("white")
                        onAccepted: if (app.found.length) app.go(app.found[0])
                        Keys.onEscapePressed: text = ""
                        Label { visible: !search.text; anchors.fill: parent; text: "Find a setting"; color: Theme.muted; font.pixelSize: 14 }
                    }
                }
                Flickable {
                    id: sideScroll
                    Layout.fillWidth: true; Layout.fillHeight: true
                    contentHeight: list.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
                    SmoothWheel { flick: sideScroll }
                    // the white pill slides to the page you pick
                    Rectangle {
                        readonly property int at: app.found.indexOf(app.page)
                        visible: at >= 0
                        y: pillY.value; width: parent.width; height: 40; radius: 12
                        color: Theme.tone("white"); border { width: 1; color: Theme.tone("#dcdce1") }
                        SpringPx { id: pillY; target: Math.max(0, app.found.indexOf(app.page)) * 43; response: 0.36; damping: 0.82 }
                    }
                    ColumnLayout {
                        id: list
                        width: parent.width; spacing: 3
                        Repeater {
                            model: app.found
                            Rectangle {
                                id: item
                                required property int modelData
                                readonly property bool on: app.page === modelData
                                Layout.fillWidth: true; Layout.preferredHeight: 40; radius: 12
                                color: !on && m.containsMouse ? Theme.tone("#dfdfe4") : Theme.clear
                                Behavior on color { ColorAnimation { duration: Theme.fast } }
                                Image { x: 13; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; sourceSize: Qt.size(40, 40); source: Theme.asset(app.pages[item.modelData][2] + ".svg") }
                                Label { x: 44; anchors.verticalCenter: parent.verticalCenter; text: app.pages[item.modelData][1]; font.weight: item.on ? Font.DemiBold : Font.Normal }
                                MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: app.go(item.modelData) }
                            }
                        }
                        Label { visible: !app.found.length; Layout.leftMargin: 12; Layout.topMargin: 6; text: "No settings match"; color: Theme.muted }
                    }
                }
            }
            // the sidebar's foot: changes save by themselves
            RowLayout {
                anchors { left: parent.left; bottom: parent.bottom; leftMargin: 24; bottomMargin: 16 }
                spacing: 7
                Rectangle { implicitWidth: 8; implicitHeight: 8; radius: 4; color: app.justSaved ? "#1e8e3e" : Theme.tone("#b8b8bd"); Behavior on color { ColorAnimation { duration: Theme.fast } } }
                Label { text: app.justSaved ? "Saved" : "Changes save automatically"; color: Theme.muted; font.pixelSize: 12 }
            }
        }

        // ---------- the page ----------
        Flickable {
            id: scroll
            anchors { left: side.right; right: parent.right; top: parent.top; bottom: parent.bottom }
            contentHeight: pageLoader.implicitHeight + 70
            clip: true; boundsBehavior: Flickable.StopAtBounds
            SmoothWheel { flick: scroll }
            Loader {
                id: pageLoader
                x: 36; y: 30 + 18 * (1 - rise.value); width: Math.min(680, scroll.width - 72)
                source: app.pages[app.page][0] + ".qml"
                asynchronous: false
                opacity: Math.min(1, rise.value * 1.4)
                Spring { id: rise; target: 1; response: 0.44; damping: 0.9 }
                onLoaded: if (Theme.motion) { rise.jump(0); rise.running = true }
            }
            ColumnLayout {
                visible: pageLoader.status === Loader.Error
                x: 36; y: 30; width: Math.min(680, scroll.width - 72); spacing: 10
                SetTitle { text: app.pages[app.page][1] }
                SetNote { text: "This page could not load. It may need a newer version of Quickshell: update with  sudo pacman -Syu" }
            }
        }
    }
}
