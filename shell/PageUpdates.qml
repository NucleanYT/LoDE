import Quickshell
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: pg
    spacing: 14
    readonly property string repo: "NucleanYT/LoDE"
    property string latest: ""          // LoDE's newest version on GitHub
    property bool asked: false          // GitHub has answered, or failed to
    property string helper: ""          // yay or paru, for AUR apps
    property var system: null           // package names with updates waiting, null while checking
    property var aur: []
    property string problem: ""
    property bool showList: false
    readonly property bool builtIn: Quickshell.shellDir.startsWith("/usr/")     // LoDE came with the system (LonaOS), which also updates it
    readonly property int total: (system?.length ?? 0) + aur.length

    function newer(a: string, b: string): bool {     // is version a newer than b?
        const x = a.split(".").map(Number), y = b.split(".").map(Number)
        for (let i = 0; i < Math.max(x.length, y.length); i++) if ((x[i] ?? 0) !== (y[i] ?? 0)) return (x[i] ?? 0) > (y[i] ?? 0)
        return false
    }
    readonly property bool lodeNew: latest !== "" && newer(latest, Theme.version)

    function check(): void {
        system = null; aur = []; problem = ""; latest = ""; asked = false
        SetHub.sh("command -v yay || command -v paru", o => pg.helper = o.trim().split("/").pop())
        SetHub.sh("if command -v checkupdates >/dev/null; then checkupdates; c=$?; [ $c = 2 ] && exit 0; [ $c = 0 ] || exit 3; else pacman -Qu; [ $? -le 1 ]; fi", (o, c) => {
            pg.system = o.split("\n").map(l => l.trim().split(" ")[0]).filter(x => x)
            if (c !== 0) pg.problem = "Couldn't check for updates. Are you online?"
        })
        SetHub.sh("(command -v yay >/dev/null && yay -Qua) || (command -v paru >/dev/null && paru -Qua) || true", o => pg.aur = o.split("\n").map(l => l.trim().split(" ")[0]).filter(x => x))
        SetHub.sh(`curl -fsSL --max-time 10 https://raw.githubusercontent.com/${repo}/main/VERSION`, (o, c) => { pg.latest = c === 0 && /^[0-9.]+$/.test(o.trim()) ? o.trim() : ""; pg.asked = true })
    }
    Component.onCompleted: check()

    SetTitle { text: "Updates" }
    SetNote { visible: pg.problem !== ""; text: pg.problem; color: "#b3261e" }

    SetGroup {
        heading: "Apps and system"
        SetRow {
            glyph: "update"
            text: pg.system === null ? "Checking…" : pg.total === 0 ? (pg.problem ? "Couldn't check" : "Everything is up to date") : pg.total + (pg.total === 1 ? " update" : " updates") + " ready"
            hint: pg.system === null ? "" : [pg.system.length ? pg.system.length + " from Arch" : "", pg.aur.length ? pg.aur.length + " from the AUR" : ""].filter(x => x).join(" · ")
            SetButton { text: pg.showList ? "Hide list" : "Show list"; visible: pg.total > 0; onClicked: pg.showList = !pg.showList }
            SetButton {
                text: "Update"; strong: pg.total > 0
                enabled: pg.system !== null
                onClicked: SetHub.inTerminal(pg.helper ? pg.helper : "sudo pacman -Syu")
            }
        }
        Flow {
            visible: pg.showList
            Layout.fillWidth: true; Layout.leftMargin: 18; Layout.rightMargin: 18; Layout.bottomMargin: 14
            spacing: 6
            Repeater {
                model: pg.showList ? [...(pg.system ?? []), ...pg.aur].slice(0, 150) : []
                Rectangle { required property string modelData; implicitWidth: n.implicitWidth + 18; implicitHeight: 26; radius: 13; color: Theme.tone("#f0f0f3")
                    Label { id: n; anchors.centerIn: parent; text: parent.modelData; font.pixelSize: 12 } }
            }
        }
        SetRow {
            text: "Opens a terminal"
            hint: (pg.helper ? "Runs " + pg.helper + ", which updates Arch packages and AUR apps together." : "Runs sudo pacman -Syu.") + " It asks for your password. Restart when it's done if the kernel or graphics driver was updated."
        }
    }

    SetGroup {
        heading: "LoDE"
        SetRow {
            glyph: "taskbar"
            text: pg.latest === "" ? "LoDE " + Theme.version : pg.lodeNew ? "LoDE " + pg.latest + " is out" : "LoDE is up to date"
            hint: !pg.asked ? "Checking GitHub…" : pg.latest === "" ? "Couldn't reach GitHub to check for a newer LoDE" : pg.builtIn ? (pg.lodeNew ? "You have " + Theme.version + ". It comes with the next system update." : "You have " + Theme.version + ". LoDE is part of your system and updates with it.") : "You have " + Theme.version + " · from github.com/" + pg.repo
            SetButton {
                visible: !pg.builtIn
                text: pg.lodeNew ? "Update LoDE" : "Reinstall"
                strong: pg.lodeNew
                onClicked: SetHub.inTerminal(`set -e; d=$(mktemp -d); echo "Downloading LoDE..."; curl -fsSL https://github.com/${pg.repo}/archive/refs/heads/main.tar.gz | tar xz -C "$d"; cd "$d"/*/; bash install.sh; echo; echo "Log out and back in to start the new LoDE."`)
            }
        }
    }
    RowLayout {
        SetButton { text: "Check again"; onClicked: pg.check() }
    }
}
