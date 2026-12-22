// Mouse-wheel scrolling for a Flickable: each notch glides about three lines, and quick notches add up.
// Touchpads move the page with your fingers, one to one. Put it inside the Flickable: SmoothWheel { flick: myFlickable }
import QtQuick

WheelHandler {
    id: wh
    required property Flickable flick
    property real step: 130                 // pixels per wheel notch
    target: null
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    property real goal: 0
    readonly property real most: Math.max(0, flick.contentHeight - flick.height)
    onWheel: e => {
        if (wh.most <= 0) return
        if (e.pixelDelta.y !== 0) {             // touchpad
            glide.stop()
            wh.flick.contentY = Math.max(0, Math.min(wh.most, wh.flick.contentY - e.pixelDelta.y))
        } else {                                // mouse wheel: 120 per notch
            const from = glide.running ? wh.goal : wh.flick.contentY
            wh.goal = Math.max(0, Math.min(wh.most, from - e.angleDelta.y / 120 * wh.step))
            glide.to = wh.goal
            glide.restart()
        }
    }
    property NumberAnimation glide: NumberAnimation { target: wh.flick; property: "contentY"; duration: 240; easing.type: Easing.OutCubic }
}
