// A real spring: `value` moves to `target` with weight, and when the target changes halfway it carries its speed along.
// It is worked out exactly for every frame, so it is as smooth as the screen (Qt's SpringAnimation is stuck at 60 steps a second).
//   Spring { id: s; target: open ? 1 : 0 }   then use s.value
import QtQuick

FrameAnimation {
    id: sp
    property real target: 0
    property real value: 0
    property real speed: 0
    property real response: 0.42        // seconds: how quick it is
    property real damping: 0.82         // 1 never overshoots, lower swings a little past the end
    property real from: NaN             // where to begin when it is created; normally at the target
    property bool ready: false
    signal settled
    running: false
    function jump(to: real): void { running = false; value = to; speed = 0 }
    onTargetChanged: if (ready) { if (Theme.motion) running = true; else { jump(target); settled() } }
    Component.onCompleted: {
        ready = true
        if (isNaN(from) || !Theme.motion) jump(target)
        else { value = from; running = value !== target }
    }
    onTriggered: {
        const dt = Math.min(frameTime, 0.034), w = 2 * Math.PI / response, z = Math.min(damping, 0.999)
        const x = value - target, wd = w * Math.sqrt(1 - z * z), e = Math.exp(-z * w * dt), c = Math.cos(wd * dt), s = Math.sin(wd * dt)
        const nx = e * (x * c + (speed + z * w * x) / wd * s)
        speed = e * (speed * c - (w * w * x + z * w * speed) / wd * s)
        if (Math.abs(nx) < 0.0008 && Math.abs(speed) < 0.02) { jump(target); settled() }
        else value = target + nx
    }
}
