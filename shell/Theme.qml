pragma Singleton
import Quickshell
import QtQuick

Singleton {
    readonly property color glass: "#eef5f5f7"
    // fully see-through light grey: fade highlights from this, never from "transparent", which is see-through *black* and makes a dark dip halfway
    readonly property color clear: "#00dcdce1"
    readonly property color night: "#e6151517"
    readonly property color paper: "#ffffff"
    readonly property color hover: "#d8d8dd"
    readonly property color ink: "#1d1d1f"
    readonly property color muted: "#6e6e73"
    readonly property color line: "#c4c4c9"
    readonly property string font: "Inter"
    readonly property string version: "0.2.3"
    readonly property int fast: 160
    readonly property int slow: 260
    readonly property list<real> curve: [0.2, 0.85, 0.25, 1, 1, 1]
    function asset(name: string): string { return Qt.resolvedUrl("assets/" + name) }
}
