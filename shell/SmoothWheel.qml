// Mouse-wheel scrolling for a Flickable: each notch glides about three lines, and quick notches add up.
// Touchpads move the page with your fingers, one to one. Put it inside the Flickable: SmoothWheel { flick: myFlickable }
import QtQuick

WheelHandler {
    id: wh
    required property Flickable flick
    property real step: 150                 // pixels per wheel notch
    target: null
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    property real goal: 0
    readonly property real most: Math.max(0, flick.contentHeight - flick.height)
    onWheel: e => {
        if (wh.most <= 0) return
        // On Wayland a mouse wheel also reports pixels (only about 15 per notch, which is what made it slow),
        // so look at what kind of device it is: only a touchpad, or a gesture with a scroll phase, moves 1:1.
        // A wheel notch is always a whole 120, or a slice of it on smooth wheels, and has no gesture phase.
        const wheel = e.angleDelta.y !== 0 && (e.angleDelta.y % 120 === 0 || e.phase === undefined || e.phase === Qt.NoScrollPhase)
        const pad = !wheel && (e.device?.type === PointerDevice.TouchPad || e.pixelDelta.y !== 0)
        if (pad) {                              // touchpad: follows the fingers, a little faster than 1:1
            glide.stop()
            wh.flick.contentY = Math.max(0, Math.min(wh.most, wh.flick.contentY - (e.pixelDelta.y || e.angleDelta.y / 8) * 1.5))
        } else if (e.angleDelta.y !== 0) {      // mouse wheel: 120 per notch (smaller steps on smooth wheels)
            const from = glide.running ? wh.goal : wh.flick.contentY
            wh.goal = Math.max(0, Math.min(wh.most, from - e.angleDelta.y / 120 * wh.step))
            glide.to = wh.goal
            glide.restart()
        }
    }
    property NumberAnimation glide: NumberAnimation { target: wh.flick; property: "contentY"; duration: 240; easing.type: Easing.OutCubic }
}
