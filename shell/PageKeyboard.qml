import Quickshell
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: pg
    spacing: 14
    readonly property var p: Desk.prefs
    property bool adding: false
    readonly property var addable: Object.keys(SetHub.layoutNames).filter(k => !SetHub.layouts.includes(k))
    function setLayouts(l: var): void { p.layouts = l; SetHub.applySystem() }

    SetTitle { text: "Keyboard and mouse" }
    SetGroup {
        heading: "Keyboard layouts"
        Repeater {
            model: SetHub.layouts
            SetRow {
                required property string modelData
                required property int index
                text: SetHub.layoutNames[modelData] ?? modelData
                hint: index === 0 ? "Used when you log in" : ""
                SetButton { text: "Move up"; visible: index > 0; onClicked: { const l = [...SetHub.layouts]; l.splice(index - 1, 0, l.splice(index, 1)[0]); pg.setLayouts(l) } }
                SetButton { text: "Remove"; visible: SetHub.layouts.length > 1; onClicked: pg.setLayouts(SetHub.layouts.filter(l => l !== modelData)) }
            }
        }
        SetPick {
            text: "Add a layout"
            options: pg.addable.map(k => [k, SetHub.layoutNames[k]])
            none: "Choose…"
            value: ""
            onPicked: v => pg.setLayouts([...SetHub.layouts, v])
        }
        SetRow {
            text: "Switch layout with"
            hint: SetHub.layouts.length > 1 ? "" : "Add a second layout to use this"
            SetChoice { enabled: SetHub.layouts.length > 1; options: [["alt_shift", "Alt + Shift"], ["win_space", "Win + Space"]]; value: pg.p.layoutSwitch; onPicked: v => { pg.p.layoutSwitch = v; SetHub.applySystem() } }
        }
    }
    SetGroup {
        heading: "Typing"
        SetRow {
            text: "Delay before a held key repeats"
            hint: pg.p.repeatDelay + " ms"
            SetSlider { from: 150; to: 1000; value: pg.p.repeatDelay; onMoved: v => pg.p.repeatDelay = Math.round(v / 25) * 25; onDone: SetHub.applySystem() }
        }
        SetRow {
            text: "Repeat speed"
            hint: pg.p.repeatRate + " per second"
            SetSlider { from: 10; to: 60; value: pg.p.repeatRate; onMoved: v => pg.p.repeatRate = Math.round(v); onDone: SetHub.applySystem() }
        }
        SetRow {
            text: "Try it here"
            SetField { implicitWidth: 260; placeholder: "Hold down a key" }
        }
        SetRow {
            text: "Num Lock on when you log in"
            SetToggle { on: pg.p.numLock; onFlipped: v => { pg.p.numLock = v; SetHub.applySystem() } }
        }
    }
    Component.onCompleted: KeyLight.watchers++
    Component.onDestruction: KeyLight.watchers--
    SetGroup {
        visible: KeyLight.there || KeyLight.missing
        heading: "Keyboard light"
        SetRow {
            visible: KeyLight.there
            text: "Brightness"; hint: KeyLight.words
            glyph: "keyglow"
            SetSlider { from: 0; to: Math.max(1, KeyLight.max); value: Math.max(0, KeyLight.level); onMoved: v => KeyLight.set(v) }
        }
        SetRow {
            visible: KeyLight.missing
            text: "Linux doesn't see this keyboard's light"
            hint: "If your keyboard has one: update everything in Settings → Updates and restart. ASUS laptops need Linux 6.14 or newer."
            glyph: "keyglow"; glyphOpacity: 0.45
        }
    }
    SetGroup {
        heading: "Mouse"
        SetRow {
            text: "Pointer speed"
            hint: pg.p.mouseSpeed === 0 ? "Normal" : pg.p.mouseSpeed < 0 ? "Slower" : "Faster"
            SetSlider { from: -1; to: 1; value: pg.p.mouseSpeed; onMoved: v => pg.p.mouseSpeed = Math.abs(v) < 0.06 ? 0 : Math.round(v * 20) / 20; onDone: SetHub.applySystem() }
        }
        SetRow {
            text: "Enhance pointer precision"
            hint: "Fast moves go further. Turn off for games and drawing."
            SetToggle { on: pg.p.pointerAccel; onFlipped: v => { pg.p.pointerAccel = v; SetHub.applySystem() } }
        }
        SetRow {
            text: "Reverse scrolling"
            hint: "Scroll the page the way you move the wheel"
            SetToggle { on: pg.p.naturalScroll; onFlipped: v => { pg.p.naturalScroll = v; SetHub.applySystem() } }
        }
        SetRow {
            text: "Swap the left and right buttons"
            hint: "For left-handed use"
            SetToggle { on: pg.p.leftHanded; onFlipped: v => { pg.p.leftHanded = v; SetHub.applySystem() } }
        }
        SetRow {
            text: "Focus a window when the pointer moves over it"
            hint: "Off: click a window to use it, like Windows"
            SetToggle { on: pg.p.focusFollowsMouse; onFlipped: v => { pg.p.focusFollowsMouse = v; SetHub.applySystem() } }
        }
    }
    SetGroup {
        heading: "Touchpad"
        SetRow {
            text: "Tap to click"
            SetToggle { on: pg.p.tapToClick; onFlipped: v => { pg.p.tapToClick = v; SetHub.applySystem() } }
        }
        SetRow {
            text: "Natural scrolling"
            hint: "Content follows your fingers, like on a phone"
            SetToggle { on: pg.p.touchpadNatural; onFlipped: v => { pg.p.touchpadNatural = v; SetHub.applySystem() } }
        }
        SetRow {
            text: "Turn off the touchpad while typing"
            SetToggle { on: pg.p.typingBlocksTouchpad; onFlipped: v => { pg.p.typingBlocksTouchpad = v; SetHub.applySystem() } }
        }
    }
}
