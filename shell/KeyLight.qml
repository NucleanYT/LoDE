pragma Singleton
// The keyboard's light. level is -1 until it is known, or when this computer has none.
import Quickshell
import QtQuick

Singleton {
    id: root
    property int level: -1
    property int max: 0
    property bool missing: false        // an ASUS laptop whose light Linux doesn't see (it needs a newer kernel)
    property int watchers: 0            // how many open panels show it: then it follows the keys on the keyboard
    readonly property bool there: max > 0 && level >= 0
    readonly property string words: !there ? "" : level === 0 ? "Off" : max === 3 ? ["Off", "Low", "Medium", "High"][level] : Math.round(level / max * 100) + "%"
    readonly property string tool: "sh " + SetHub.quote(Quickshell.shellDir + "/../tools/lode-keylight.sh")
    function read(): void {
        SetHub.sh(tool + " status", o => {
            const m = o.trim().match(/^(\d+) (\d+)$/)
            root.missing = o.trim() === "missing"
            root.max = m ? Number(m[2]) : 0
            root.level = m ? Number(m[1]) : -1
        })
    }
    function set(n: real): void { const to = Math.round(n); if (to !== level) { level = to; SetHub.sh(tool + " set " + to) } }
    onWatchersChanged: if (watchers > 0) read()
    Timer { running: root.watchers > 0 && root.there; interval: 1000; repeat: true; onTriggered: root.read() }
}
