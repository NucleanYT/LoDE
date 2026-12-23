import Quickshell
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: pg
    spacing: 14
    property var info: ({})
    readonly property bool lona: (info.system ?? "").startsWith("LonaOS")
    Component.onCompleted: SetHub.sh([
        ". /etc/os-release 2>/dev/null; echo \"system=${PRETTY_NAME:-Linux}\"",
        "echo \"hyprland=$(hyprctl version 2>/dev/null | sed -n 's/^Tag: *v\\{0,1\\}\\([^ ,]*\\).*/\\1/p' | head -1)\"",
        "echo \"quickshell=$(qs --version 2>/dev/null | sed -n 's/^Quickshell \\([^ ]*\\).*/\\1/p' | head -1)\"",
        "echo \"kernel=$(uname -r)\"",
        "echo \"name=$(cat /etc/hostname 2>/dev/null || uname -n)\"",
        "echo \"cpu=$(sed -n 's/^model name[^:]*: *//p' /proc/cpuinfo | head -1) ($(nproc) threads)\"",
        "echo \"memory=$(awk '/MemTotal/ {printf \"%.0f GB\", $2/1048576}' /proc/meminfo)\"",
        "echo \"disk=$(df -h --output=avail,size / | tail -1 | awk '{print $1 \" free of \" $2}')\"",
        "echo \"graphics=$(lspci 2>/dev/null | sed -n 's/.*\\(VGA\\|3D\\)[^:]*: *//p' | sed 's/Corporation //' | head -2 | paste -sd ';' | sed 's/;/, /g')\"",
        "echo \"screens=$(hyprctl monitors -j 2>/dev/null | grep -oE '\"(width|height)\": [0-9]+' | awk '{print $2}' | paste -d x - - | paste -sd ',' | sed 's/,/, /g')\"",
        "echo \"uptime=$(uptime -p 2>/dev/null | sed 's/^up //')\""
    ].join("; "), out => { const o = {}; for (const l of out.split("\n")) { const i = l.indexOf("="); if (i > 0) o[l.slice(0, i)] = l.slice(i + 1) } pg.info = o })

    SetTitle { text: "About" }
    RowLayout {
        spacing: 16; Layout.bottomMargin: 8
        Image { sourceSize: Qt.size(128, 128); source: Theme.asset(pg.lona ? "lonaos.svg" : "logo-dark.svg"); Layout.preferredWidth: 64; Layout.preferredHeight: 64 }
        ColumnLayout {
            spacing: 2
            Label { text: pg.lona ? pg.info.system : "LoDE " + Theme.version; font.pixelSize: 20; font.weight: Font.Bold }
            Label { text: pg.lona ? "with LoDE " + Theme.version + ", the Lona Desktop Environment" : "Lona Desktop Environment"; color: Theme.muted }
        }
    }
    SetGroup {
        heading: "This computer"
        Repeater {
            model: [["Computer name", "name"], ["Processor", "cpu"], ["Memory", "memory"], ["Graphics", "graphics"], ["Screens", "screens"], ["Free space", "disk"], ["Turned on for", "uptime"]]
            SetRow {
                required property var modelData
                text: modelData[0]
                Label { text: pg.info[modelData[1]] || "…"; color: Theme.muted; horizontalAlignment: Text.AlignRight; Layout.maximumWidth: 400; elide: Text.ElideRight }
            }
        }
    }
    SetGroup {
        heading: "Software"
        Repeater {
            model: [["System", "system"], ["Hyprland", "hyprland"], ["Quickshell", "quickshell"], ["Linux kernel", "kernel"]]
            SetRow {
                required property var modelData
                text: modelData[0]
                Label { text: pg.info[modelData[1]] || "…"; color: Theme.muted; horizontalAlignment: Text.AlignRight; Layout.maximumWidth: 400; elide: Text.ElideRight }
            }
        }
    }
}
