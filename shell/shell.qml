//@ pragma UseQApplication
// LoDE: the Lona Desktop Environment shell.
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

ShellRoot {
    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            WlrLayershell.namespace: "lode-wallpaper"
            WlrLayershell.layer: WlrLayer.Background
            exclusionMode: ExclusionMode.Ignore
            anchors { left: true; right: true; top: true; bottom: true }
            color: Theme.ink
            Image { id: under; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; sourceSize.width: width * Screen.devicePixelRatio }
            Image {
                id: over
                anchors.fill: parent
                source: Desk.wallpaperUrl
                sourceSize.width: width * Screen.devicePixelRatio
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                opacity: 0
                onSourceChanged: opacity = 0
                onStatusChanged: if (status === Image.Ready) fade.restart()
                NumberAnimation { id: fade; target: over; property: "opacity"; from: 0; to: 1; duration: 700; easing.type: Easing.InOutQuad; onFinished: under.source = over.source }
            }
        }
    }
    Variants {
        model: Quickshell.screens
        Bar { required property var modelData; screen: modelData }
    }
    StartMenu {}
    Toasts {}
    Services {}

    IpcHandler {
        target: "lode"
        function start(): void { Desk.startOpen = !Desk.startOpen }
        function close(): void { Desk.startOpen = false }
        function wallpaper(): void { Desk.nextWallpaper() }
    }
}
