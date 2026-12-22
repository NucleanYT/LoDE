// The same spring for pixels: done when it is a twentieth of a pixel away.
import QtQuick
Spring { onTriggered: if (running && Math.abs(value - target) < 0.05 && Math.abs(speed) < 4) { jump(target); settled() } }
