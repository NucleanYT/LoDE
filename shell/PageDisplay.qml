import Quickshell
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: pg
    spacing: 14
    readonly property var p: Desk.prefs
    property var screens: []
    property var before: null        // settings to go back to if the new ones aren't kept
    property int countdown: 0

    function load(): void {
        SetHub.sh("hyprctl monitors all -j", out => { try { pg.screens = JSON.parse(out) } catch (e) { pg.screens = [] } })
    }
    Component.onCompleted: { load(); SetHub.sh("command -v hyprsunset", (o, c) => pg.hasSunset = c === 0); SetHub.sh("brightnessctl -c backlight -m", (o, c) => { if (c === 0 && o.trim()) pg.bright = parseInt(o.split(",")[3]) }) }
    property bool hasSunset: true
    property int bright: -1          // -1: no built-in screen brightness control

    function rate(m: string): real { return parseFloat(m.split("@")[1]) }
    function res(m: string): string { return m.split("@")[0] }
    function modeOf(s: var): string { return s.width + "x" + s.height + "@" + s.refreshRate.toFixed(2) }
    // every screen's settings, with one screen changed, placed left to right in the given order
    function change(name: string, what: var, order: var): void {
        // what to go back to: the saved settings, or else exactly how the screens are now, so going back also works without logging out
        const saved = p.monitors ?? {}
        before = Object.keys(saved).length ? JSON.parse(JSON.stringify(saved))
            : Object.fromEntries(screens.filter(s => !s.disabled).map(s => [s.name, { mode: modeOf(s), scale: s.scale, x: s.x, y: s.y, transform: s.transform ?? 0 }]))
        const list = (order ?? [...screens].filter(s => !s.disabled).sort((a, b) => a.x - b.x).map(s => s.name))
        const out = {}
        let x = 0
        for (const n of list) {
            const s = screens.find(s => s.name === n)
            const m = Object.assign({ mode: modeOf(s), scale: s.scale, transform: s.transform ?? 0 }, (p.monitors ?? {})[n] ?? {}, n === name ? what : {})
            const [w, h] = res(m.mode).split("x").map(Number)
            m.x = x; m.y = 0
            x += Math.round((m.transform % 2 ? h : w) / m.scale)      // turned screens are as wide as they are high
            out[n] = m
        }
        p.monitors = out
        SetHub.applySystem()
        countdown = 15; tick.start()
        reload.restart()
    }
    function keep(): void { tick.stop(); countdown = 0; before = null }
    function undo(): void {
        tick.stop(); countdown = 0
        p.monitors = before ?? {}; before = null
        SetHub.applySystem(); reload.restart()
    }
    // leaving the page or closing Settings without pressing Keep goes back too
    Component.onDestruction: if (countdown > 0) undo()
    Timer { id: tick; interval: 1000; repeat: true; onTriggered: if (--pg.countdown <= 0) pg.undo() }
    Timer { id: reload; interval: 1500; onTriggered: pg.load() }

    SetTitle { text: "Display" }

    // after a change: keep it, or it goes back by itself
    Rectangle {
        visible: pg.countdown > 0
        Layout.fillWidth: true; implicitHeight: 64; radius: 18; color: Theme.ink
        Label { x: 20; anchors.verticalCenter: parent.verticalCenter; color: Theme.tone("white"); font.weight: Font.DemiBold
            text: "Keep these display settings? Going back in " + pg.countdown + " s" }
        RowLayout {
            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } spacing: 8
            SetButton { text: "Go back"; onClicked: pg.undo() }
            SetButton { text: "Keep"; onClicked: pg.keep() }
        }
    }

    Repeater {
        model: pg.screens.filter(s => !s.disabled)
        SetGroup {
            id: scr
            required property var modelData
            readonly property var modes: [...new Set(modelData.availableModes.map(m => m.replace("Hz", "")))]
            readonly property var sizes: [...new Set(modes.map(m => pg.res(m)))].sort((a, b) => { const [aw, ah] = a.split("x").map(Number), [bw, bh] = b.split("x").map(Number); return bw * bh - aw * ah })
            readonly property string size: modelData.width + "x" + modelData.height
            readonly property var rates: modes.filter(m => pg.res(m) === size).sort((a, b) => pg.rate(b) - pg.rate(a))
            heading: (modelData.make && modelData.model ? modelData.make + " " + modelData.model : modelData.description) + " (" + modelData.name + ")"
            SetPick {
                text: "Resolution"
                options: scr.sizes.map(s => [s, s.replace("x", " × ") + (s === scr.sizes[0] ? "  (best)" : "")])
                value: scr.size
                onPicked: v => { const best = scr.modes.filter(m => pg.res(m) === v).sort((a, b) => pg.rate(b) - pg.rate(a))[0]; pg.change(scr.modelData.name, { mode: best }) }
            }
            SetPick {
                text: "Refresh rate"
                hint: "Higher is smoother"
                options: [Math.round(scr.modelData.refreshRate), ...scr.rates.map(m => Math.round(pg.rate(m)))].filter((r, i, a) => a.indexOf(r) === i).sort((a, b) => b - a).map(r => [r, r + " Hz"])
                value: Math.round(scr.modelData.refreshRate)
                onPicked: v => pg.change(scr.modelData.name, { mode: scr.rates.find(m => Math.round(pg.rate(m)) === v) })
            }
            SetRow {
                text: "Size of text and apps"
                hint: Math.round(scr.modelData.scale * 100) + "%"
                SetChoice {
                    options: [[1, "100%"], [1.25, "125%"], [1.5, "150%"], [1.75, "175%"], [2, "200%"]]
                    value: Math.round(scr.modelData.scale * 4) / 4
                    onPicked: v => pg.change(scr.modelData.name, { scale: v })
                }
            }
        }
    }

    SetGroup {
        id: arrange
        heading: "Arrange screens"
        visible: pg.screens.filter(s => !s.disabled).length > 1
        readonly property var order: pg.screens.filter(s => !s.disabled).sort((a, b) => a.x - b.x)
        SetNote { Layout.margins: 18; Layout.bottomMargin: 6; text: "From left to right, the way they stand on your desk." }
        Repeater {
            model: arrange.order
            SetRow {
                required property var modelData
                required property int index
                text: (index + 1) + ".  " + (modelData.make && modelData.model ? modelData.make + " " + modelData.model : modelData.name)
                hint: modelData.name + " · " + modelData.width + " × " + modelData.height
                SetButton { text: "Move left"; enabled: index > 0
                    onClicked: { const o = arrange.order.map(s => s.name); o.splice(index - 1, 0, o.splice(index, 1)[0]); pg.change("", {}, o) } }
            }
        }
    }

    SetGroup {
        heading: "Comfort"
        SetRow {
            visible: pg.bright >= 0
            text: "Brightness"
            hint: pg.bright + "%"
            SetSlider { from: 1; to: 100; value: pg.bright; onMoved: v => { pg.bright = Math.round(v); SetHub.sh("brightnessctl -c backlight set " + pg.bright + "%") } }
        }
        SetRow {
            text: "Night light"
            hint: pg.hasSunset ? "Warmer colours that are easier on your eyes at night" : "Needs hyprsunset: sudo pacman -S hyprsunset"
            SetToggle { enabled: pg.hasSunset; on: pg.p.nightLight; onFlipped: v => { pg.p.nightLight = v; Desk.save() } }
        }
        SetRow {
            visible: pg.p.nightLight
            text: "Warmth"
            hint: pg.p.nightWarmth + " K"
            SetSlider { from: 6000; to: 2500; value: pg.p.nightWarmth; onMoved: v => pg.p.nightWarmth = Math.round(v / 100) * 100; onDone: Desk.save() }
        }
    }
}
