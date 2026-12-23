// The highlight behind a taskbar button. There is only one of each kind: it glides from button to button instead of
// going out here and lighting up there. It sits exactly on its button, also while that button moves or gets wider.
import QtQuick
Rectangle {
    id: plate
    property Item over: null            // the button it belongs behind, or null for none
    property Item last: null
    readonly property bool lit: over !== null
    property real fromX: 0              // where it set off, and how much of the way is left
    property real fromWidth: 0
    onOverChanged: {
        if (!over || over === last) return
        const go = last !== null && opacity > 0.2 && Theme.motion
        fromX = x; fromWidth = width
        way.jump(go ? 1 : 0)
        last = over
        way.running = go
    }
    Spring { id: way; target: 0; response: 0.3; damping: 1 }
    x: (last?.x ?? 0) * (1 - way.value) + fromX * way.value
    width: Math.max(0, (last?.width ?? 0) * (1 - way.value) + fromWidth * way.value)
    y: 3; z: -1; height: 38; radius: 13
    opacity: lit ? 1 : 0
    visible: opacity > 0.01
    Behavior on opacity { NumberAnimation { duration: Theme.fast } }
}
