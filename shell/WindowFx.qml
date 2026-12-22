// Minimising: a picture of the window shrinks into its taskbar button, and grows back out of it when it returns.
// Hyprland (hypr/lode.lua) says which window and where; it hides the real window when the picture is in place (lode.hide)
// and shows it again when the picture has arrived (lode.show). If anything takes too long, lode.lua does it without the picture.
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick

Scope {
    id: fx
    ListModel { id: flights }
    property var tops: ({})             // address -> window

    function start(way: string, address: string, x: real, y: real, w: real, h: real): void {
        const top = Hyprland.toplevels.values.find(t => t.address === address)?.wayland ?? null
        const screen = Quickshell.screens.find(s => x + w / 2 >= s.x && x + w / 2 < s.x + s.width && y + h / 2 >= s.y && y + h / 2 < s.y + s.height) ?? Quickshell.screens[0]
        const bar = Desk.bars.find(b => b.screen === screen)
        if (!top || !bar || !Theme.motion) { arrive(way, address); return }
        const to = bar.spotOf(top)
        tops[address] = top
        flights.append({ way: way, address: address, screenName: screen.name, wx: x - screen.x, wy: y - screen.y, ww: w, wh: h, bx: to.x, by: to.y })
    }
    function arrive(way: string, address: string): void { Hyprland.dispatch(way === "min" ? `lode.hide("0x${address}")` : `lode.show("0x${address}")`) }
    function drop(address: string): void { for (let i = 0; i < flights.count; i++) if (flights.get(i).address === address) { flights.remove(i); break } }

    Connections {
        target: Hyprland
        function onRawEvent(e) {
            if (e.name !== "custom" || !e.data.startsWith("lode:")) return
            const [way, address, x, y, w, h] = e.data.slice(5).split(",")
            fx.start(way, address, Number(x), Number(y), Number(w), Number(h))
        }
    }

    // only there while something flies, so games keep the screen to themselves
    LazyLoader {
        active: flights.count > 0
        PanelWindow {
            id: win
            WlrLayershell.namespace: "lode-fx"
            WlrLayershell.layer: WlrLayer.Top
            exclusionMode: ExclusionMode.Ignore
            screen: Quickshell.screens.find(s => s.name === (flights.count ? flights.get(0).screenName : "")) ?? Quickshell.screens[0]
            anchors { left: true; right: true; top: true; bottom: true }
            color: "transparent"
            mask: Region {}
            Repeater {
                model: flights
                ClippingRectangle {
                    id: ghost
                    required property string way
                    required property string address
                    required property real wx
                    required property real wy
                    required property real ww
                    required property real wh
                    required property real bx
                    required property real by
                    readonly property bool down: way === "min"
                    property real t: down ? 0 : 1           // 0: the window, 1: its taskbar button
                    // sideways it hurries, downwards it falls: the path bends towards the button
                    readonly property real across: 1 - Math.pow(1 - t, 1.6)
                    readonly property real fall: Math.pow(t, 1.35)
                    readonly property real k: 1 - t * (1 - Math.max(0.03, 34 / ww))
                    width: ww; height: wh
                    x: (wx + ww / 2) * (1 - across) + bx * across - ww / 2
                    y: (wy + wh / 2) * (1 - fall) + by * fall - wh / 2
                    scale: k
                    opacity: !view.hasContent ? 0 : t < 0.74 ? 1 : 1 - (t - 0.74) / 0.26
                    radius: Desk.prefs.rounding
                    color: "transparent"
                    ScreencopyView {
                        id: view
                        anchors.fill: parent
                        captureSource: fx.tops[ghost.address] ?? null
                    }
                    // the real window only goes once the picture has really been on the screen, so there is never a gap
                    property int seen: 0
                    Connections {
                        target: view.hasContent && ghost.seen < 2 ? ghost.Window.window : null
                        function onFrameSwapped() { if (++ghost.seen === 2) go.start(); else ghost.Window.window.update() }
                    }
                    Timer { running: view.hasContent && ghost.seen < 2; interval: 60; onTriggered: { ghost.seen = 2; go.start() } }
                    SequentialAnimation {
                        id: go
                        ScriptAction { script: if (ghost.down) fx.arrive("min", ghost.address) }
                        NumberAnimation { target: ghost; property: "t"; to: ghost.down ? 1 : 0; duration: ghost.down ? 340 : 300; easing.type: Easing.BezierSpline; easing.bezierCurve: ghost.down ? [0.45, 0, 0.3, 1, 1, 1] : [0.2, 0.7, 0.1, 1, 1, 1] }
                        ScriptAction { script: if (!ghost.down) fx.arrive("back", ghost.address) }
                        PauseAnimation { duration: ghost.down ? 0 : 60 }
                        ScriptAction { script: fx.drop(ghost.address) }
                    }
                    // no picture came: lode.lua has moved the window by now, so give up
                    Timer { running: !view.hasContent; interval: 500; onTriggered: fx.drop(ghost.address) }
                }
            }
        }
    }
}
