import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: pg
    spacing: 14
    readonly property var nodes: Pipewire.nodes.values.filter(n => n.audio)
    readonly property var outputs: nodes.filter(n => n.isSink && !n.isStream)
    readonly property var inputs: nodes.filter(n => !n.isSink && !n.isStream)
    readonly property var apps: nodes.filter(n => n.isStream && !n.isSink)
    readonly property var out: Pipewire.defaultAudioSink
    readonly property var mic: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [pg.out, pg.mic, ...pg.outputs, ...pg.inputs, ...pg.apps].filter(x => x) }

    function label(n: var): string { return n.description || n.nickname || n.name }
    function pct(n: var): string { return n ? (n.audio.muted ? "Muted" : Math.round(n.audio.volume * 100) + "%") : "" }

    SetTitle { text: "Sound" }
    SetNote { visible: !Pipewire.ready; text: "Sound isn't running. Log out and back in, or check that pipewire and wireplumber are installed." }

    SetGroup {
        heading: "Output"
        SetRow {
            text: "Volume"
            glyph: pg.out?.audio.muted ? "mute" : "volume"
            hint: pg.out ? pg.pct(pg.out) : "No speakers or headphones found"
            SetSlider { enabled: !!pg.out; value: pg.out?.audio.volume ?? 0; onMoved: v => { pg.out.audio.volume = v; pg.out.audio.muted = false } }
            SetToggle { enabled: !!pg.out; on: !(pg.out?.audio.muted ?? false); onFlipped: v => pg.out.audio.muted = !v }
        }
        SetPick {
            visible: pg.outputs.length > 0
            text: "Play sound through"
            options: pg.outputs.map(n => [n.id, pg.label(n)])
            value: pg.out?.id ?? -1
            searchable: false
            onPicked: v => Pipewire.preferredDefaultAudioSink = pg.outputs.find(n => n.id === v)
        }
    }

    SetGroup {
        heading: "Input"
        SetRow {
            text: "Microphone"
            glyph: "mic"
            hint: pg.mic ? pg.pct(pg.mic) : "No microphone found"
            SetSlider { enabled: !!pg.mic; value: pg.mic?.audio.volume ?? 0; onMoved: v => { pg.mic.audio.volume = v; pg.mic.audio.muted = false } }
            SetToggle { enabled: !!pg.mic; on: !(pg.mic?.audio.muted ?? false); onFlipped: v => pg.mic.audio.muted = !v }
        }
        SetPick {
            visible: pg.inputs.length > 0
            text: "Record sound from"
            options: pg.inputs.map(n => [n.id, pg.label(n)])
            value: pg.mic?.id ?? -1
            searchable: false
            onPicked: v => Pipewire.preferredDefaultAudioSource = pg.inputs.find(n => n.id === v)
        }
    }

    SetGroup {
        heading: "Apps playing sound"
        Repeater {
            model: pg.apps
            SetRow {
                required property var modelData
                icon: modelData.properties["application.icon-name"] ?? ""
                text: modelData.properties["application.name"] ?? pg.label(modelData)
                hint: (modelData.properties["media.name"] ?? "") + (modelData.properties["media.name"] ? " · " : "") + pg.pct(modelData)
                SetSlider { implicitWidth: 180; value: modelData.audio.volume; onMoved: v => { modelData.audio.volume = v; modelData.audio.muted = false } }
                SetToggle { on: !modelData.audio.muted; onFlipped: v => modelData.audio.muted = !v }
            }
        }
        SetRow { visible: !pg.apps.length; text: "No apps are playing sound right now" }
    }
}
