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
            color: "#1d1d1f"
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
                ParallelAnimation {
                    id: fade
                    NumberAnimation { target: over; property: "opacity"; from: 0; to: 1; duration: Theme.motion ? 650 : 0; easing.type: Easing.OutCubic }
                    NumberAnimation { target: over; property: "scale"; from: 1.06; to: 1; duration: Theme.motion ? 1300 : 0; easing.type: Easing.OutQuint }
                    onFinished: under.source = over.source
                }
            }
        }
    }
    Variants {
        model: Quickshell.screens
        Bar { required property var modelData; screen: modelData }
    }
    StartMenu {}
    QuickSettings {}
    CalendarPanel {}
    Toasts {}
    WindowFx {}
    Services {}

    IpcHandler {
        target: "lode"
        function start(): void { Desk.panelScreen = Desk.screenInUse(); Desk.startOpen = !Desk.startOpen }
        function close(): void { Desk.startOpen = false; Desk.quickOpen = false; Desk.calendarOpen = false }
        function calendar(): void { Desk.panelScreen = Desk.screenInUse(); Desk.calendarOpen = !Desk.calendarOpen }
        function quick(): void { Desk.panelScreen = Desk.screenInUse(); Desk.quickOpen = !Desk.quickOpen }
        function wallpaper(): void { Desk.nextWallpaper() }
        // Win + T: tiling on or off, saved and applied through system.lua
        function tiling(): void {
            Desk.prefs.tiling = !Desk.prefs.tiling
            SetHub.applySystem()
            Quickshell.execDetached(["gdbus", "call", "--session", "--dest", "org.freedesktop.Notifications", "--object-path", "/org/freedesktop/Notifications",
                "--method", "org.freedesktop.Notifications.Notify", "LoDE", "uint32 0", "view-grid", Desk.prefs.tiling ? "Tiling on" : "Tiling off",
                Desk.prefs.tiling ? "Windows now share the screen side by side. Win + T to switch back." : "Windows float again, like on Windows.", "@as []", "@a{sv} {}", "int32 3000"])
        }
    }
}
