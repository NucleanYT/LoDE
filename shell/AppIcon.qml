// App icon with a rounded letter tile when the icon theme has nothing.
import Quickshell
import Quickshell.Widgets
import QtQuick
Item {
    id: root
    property string icon
    property string name
    property bool plain: false       // on black: a white letter tile instead of a black one
    readonly property string path: icon === "" ? "" : /^(image|file):/.test(icon) ? icon : icon.startsWith("/") ? "file://" + icon
        : Quickshell.iconPath(icon, true) || Quickshell.iconPath(icon.toLowerCase(), true) || Quickshell.iconPath(icon.toLowerCase() + "-desktop", true)
        || (/\.exe$/i.test(icon) ? Quickshell.iconPath("application-x-ms-dos-executable", true) : "")      // a Windows app that isn't in Start, like an installer
    implicitWidth: 26
    implicitHeight: 26
    IconImage {
        anchors.fill: parent
        visible: root.path !== ""
        source: root.path
        asynchronous: true
        mipmap: true
    }
    Rectangle {
        anchors.fill: parent
        visible: root.path === ""
        radius: width * 0.28
        color: root.plain ? Theme.tone("white") : Theme.ink
        Label { anchors.centerIn: parent; text: root.name.charAt(0).toUpperCase(); color: root.plain ? Theme.ink : Theme.tone("white"); font.pixelSize: root.width * 0.5; font.weight: Font.DemiBold }
    }
}
