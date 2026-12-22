import Quickshell
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: pg
    spacing: 14
    readonly property var p: Desk.prefs
    // what apps really use now, read back after every change
    property bool dark: false
    property bool busy: false
    Component.onCompleted: SetHub.sh("gsettings get org.gnome.desktop.interface color-scheme", o => pg.dark = o.includes("dark"))
    function setDark(v: bool): void {
        busy = true; dark = v
        p.darkApps = v ? "on" : "off"
        SetHub.sh(Desk.darkScript(v), o => { pg.dark = o.includes("dark"); pg.busy = false })
    }
    // the file picker lives in its own file, so this page still opens if Qt's dialog module is missing
    Loader { id: picker; active: false; source: "WallpaperPicker.qml"; onLoaded: item.open() }

    SetTitle { text: "Personalize" }
    SetGroup {
        heading: "Wallpaper"
        GridLayout {
            Layout.margins: 14; Layout.fillWidth: true; columns: 3; columnSpacing: 12; rowSpacing: 12
            Repeater {
                model: Desk.wallpapers
                Item {
                    id: thumb
                    required property string modelData
                    readonly property bool on: (pg.p.wallpaper || "night") === modelData
                    Layout.fillWidth: true; Layout.preferredHeight: width * 0.56
                    Image { anchors.fill: parent; source: Theme.asset("wallpapers/" + thumb.modelData + ".jpg"); sourceSize.width: 400; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                    // a white frame rounds the picture's corners
                    Rectangle { anchors { fill: parent; margins: -6 } radius: 20; color: "transparent"; border { width: 10; color: "white" } }
                    Rectangle { z: 1; anchors { fill: parent; margins: -7 } radius: 21; color: "transparent"; border { width: 3; color: Theme.ink } opacity: thumb.on ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.fast } } }
                    Rectangle { anchors { left: parent.left; bottom: parent.bottom; margins: 10 } width: n.implicitWidth + 18; height: 26; radius: 13; color: "#cc000000"
                        Label { id: n; anchors.centerIn: parent; text: thumb.modelData.charAt(0).toUpperCase() + thumb.modelData.slice(1); color: "white"; font.pixelSize: 12; font.weight: Font.DemiBold } }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { pg.p.wallpaper = thumb.modelData; Desk.save() } }
                }
            }
        }
        SetRow {
            text: "Your own picture"
            hint: pg.p.wallpaper.startsWith("/") ? pg.p.wallpaper : "JPG, PNG or WebP"
            SetButton { text: "Choose…"; onClicked: { if (picker.active && picker.item) picker.item.open(); else picker.active = true } }
        }
    }
    SetGroup {
        heading: "Apps"
        SetRow {
            text: "Dark mode for apps"
            hint: "Apps that support it, like Firefox, Files and most GTK apps, switch to dark colours"
            SetToggle { enabled: !pg.busy; on: pg.dark; onFlipped: v => pg.setDark(v) }
        }
    }
    SetGroup {
        heading: "Windows"
        SetRow {
            text: "Rounded corners"
            hint: pg.p.rounding === 0 ? "Square" : pg.p.rounding + " px"
            SetSlider { from: 0; to: 28; value: pg.p.rounding; onMoved: v => pg.p.rounding = Math.round(v); onDone: SetHub.applySystem() }
        }
        SetRow {
            text: "Space between windows"
            hint: pg.p.gaps === 0 ? "None" : pg.p.gaps + " px"
            SetSlider { from: 0; to: 32; value: pg.p.gaps; onMoved: v => pg.p.gaps = Math.round(v / 2) * 2; onDone: SetHub.applySystem() }
        }
        SetRow {
            text: "Animations"
            hint: "Windows and menus open and close smoothly"
            SetToggle { on: pg.p.animations; onFlipped: v => { pg.p.animations = v; SetHub.applySystem() } }
        }
        SetRow {
            text: "Shadows"
            SetToggle { on: pg.p.shadows; onFlipped: v => { pg.p.shadows = v; SetHub.applySystem() } }
        }
        SetRow {
            text: "Blur behind the taskbar and Start"
            hint: "Turn off for more speed on older computers"
            SetToggle { on: pg.p.blur; onFlipped: v => { pg.p.blur = v; SetHub.applySystem() } }
        }
    }
}
