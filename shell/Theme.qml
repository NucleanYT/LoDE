pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    // Dark mode (Settings → Personalize, or quick settings) turns the taskbar, Start, quick settings,
    // notifications and Settings dark too. Desk sets this from the saved setting.
    property bool dark: false
    property bool motion: true      // Settings → Personalize → Animations
    readonly property color glass: dark ? "#ee1f1f22" : "#eef5f5f7"
    // fully see-through grey: fade highlights from this, never from "transparent", which is see-through *black* and makes a dark dip halfway
    readonly property color clear: dark ? "#0048484d" : "#00dcdce1"
    readonly property color night: "#e6151517"
    readonly property color paper: dark ? "#2c2c2f" : "#ffffff"
    readonly property color hover: dark ? "#4c4c51" : "#d8d8dd"
    readonly property color ink: dark ? "#f2f2f4" : "#1d1d1f"
    readonly property color muted: dark ? "#a1a1a6" : "#6e6e73"
    readonly property color line: dark ? "#606065" : "#c4c4c9"
    // the same greys, turned around for dark mode: every fixed colour in LoDE goes through here
    readonly property var darkTones: ({
        "white": "#2c2c2f", "#ffffff": "#2c2c2f", "#000000": "#ffffff", "#f5f5f7": "#1c1c1e",
        "#f0f0f3": "#343437", "#ececf0": "#38383c", "#e8e8ed": "#3b3b3f", "#e8e8ec": "#262629",
        "#e5e5ea": "#3e3e42", "#e4e4e9": "#3a3a3e", "#e0e0e5": "#444448", "#dfdfe4": "#444448",
        "#dcdce1": "#48484d", "#d8d8dd": "#4c4c51", "#d2d2d7": "#525257", "#c8c8cd": "#5c5c61",
        "#c4c4c9": "#606065", "#b8b8bd": "#6c6c71", "#86868b": "#8e8e93", "#3a3a3d": "#d8d8dd",
        "#1d1d1f": "#f2f2f4", "#30000000": "#30ffffff", "#26000000": "#26ffffff", "#18000000": "#1cffffff",
        "#40ffffff": "#40000000", "#00ffffff": "#002c2c2f"
    })
    function tone(c: string): color { return dark ? (darkTones[c] ?? c) : c }
    readonly property string font: "Inter"
    readonly property string version: "0.3.7"
    readonly property int fast: motion ? 160 : 0
    readonly property int slow: motion ? 300 : 0
    readonly property list<real> curve: [0.32, 0.72, 0, 1, 1, 1]
    // on LonaOS the Start button has the system's logo, everywhere else LoDE's own
    FileView { id: osFile; path: Quickshell.env("LODE_OS_RELEASE") || "/etc/os-release"; blockLoading: true; printErrors: false }
    readonly property bool lona: /^ID="?lonaos"?$/m.test(osFile.text())
    // icons come in a dark and a light (-light) version; dark mode swaps them, so they always stand out
    function asset(name: string): string {
        if (dark && name.startsWith("logo-dark")) name = "logo-light.svg"
        else if (dark && name.endsWith(".svg") && !name.includes("/"))
            name = name.endsWith("-light.svg") ? name.replace("-light.svg", ".svg") : name.replace(".svg", "-light.svg")
        return Qt.resolvedUrl("assets/" + name)
    }
}
