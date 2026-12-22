// Icons: pick an icon theme you have, or get a new one from gnome-look.org and use it with one click.
// The taskbar and Start restart for a moment to load the new icons.
import Quickshell
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: pg
    spacing: 14
    readonly property var p: Desk.prefs
    readonly property string tool: SetHub.quote(Quickshell.shellDir + "/../tools/lode-icons.sh")

    // ---------- on this computer
    property var installed: []
    property string now: ""
    property string applying: ""
    function load(): void {
        // the dark versions come with their theme and are used by themselves in dark mode, so they aren't listed
        SetHub.sh("sh " + tool + " list", o => pg.installed = o.split("\n").filter(t => t && !/-(dark|Dark|Night)$/.test(t)))
    }
    readonly property string inUse: p.iconTheme || "hicolor"
    function use(theme: string): void {
        p.iconTheme = theme; Desk.save()
        pg.applying = theme
        Desk.flushNow()     // saved before the taskbar restarts and reads it
        SetHub.sh("sh " + tool + " apply " + SetHub.quote(theme) + " auto", () => { pg.applying = ""; SetHub.applySystem() })
    }

    // ---------- gnome-look.org: category 132 is "Full Icon Themes"
    property var store: []
    property string sort: "down"        // down: most downloaded, high: best rated, new: newest
    property int pageNo: 0
    property int asked: 0
    property bool more: false
    property string storeState: ""      // "", "loading", "error"
    property var busy: ({})             // item id -> what it is doing ("Installing…")
    property var chosen: ({})           // item id -> file number picked from its variants
    property var problems: ({})         // item id -> what went wrong
    // only files LoDE can use: archives, and not the Windows or macOS versions some themes come with
    function usable(name: string): bool {
        return /\.(tar(\.(gz|xz|bz2|zst))?|tgz|txz|zip|7z)$/i.test(name)
    }
    function fetch(again: bool): void {
        if (!again) { pageNo = 0; store = [] }
        storeState = "loading"
        const mine = ++asked        // an older, slower answer must not end up in a newer list
        const url = "https://api.gnome-look.org/ocs/v1/content/data?format=json&categories=132&pagesize=12"
            + "&sortmode=" + sort + "&page=" + pageNo + (search.text.trim() ? "&search=" + encodeURIComponent(search.text.trim()) : "")
        SetHub.sh("curl -fsSL -m 25 " + SetHub.quote(url), (o, code) => {
            if (!pg || mine !== pg.asked) return      // left the page, or asked for something newer
            let d = null
            try { d = JSON.parse(o) } catch (e) {}
            if (code !== 0 || !d || d.status !== "ok") { pg.storeState = "error"; return }
            const items = (d.data ?? []).map(it => {
                const files = []
                for (let i = 1; it["downloadname" + i] !== undefined; i++)
                    if (it["downloadlink" + i] && pg.usable(it["downloadname" + i])) files.push([i, it["downloadname" + i], it["downloadlink" + i]])
                return { id: String(it.id), name: it.name, by: it.personid, downloads: Number(it.downloads) || 0,
                         score: Number(it.score) || 0, pic: it.smallpreviewpic1 || it.previewpic1 || "", files: files, page: it.detailpage }
            })
            pg.store = pg.store.concat(items)
            pg.more = pg.store.length < Number(d.totalitems)
            pg.storeState = ""
        })
    }
    function mark(map: string, id: string, v: var): void { const m = Object.assign({}, pg[map]); if (v === undefined) delete m[id]; else m[id] = v; pg[map] = m }
    function install(item: var): void {
        const f = item.files.find(f => f[0] === (chosen[item.id] ?? item.files[0][0]))
        mark("busy", item.id, "Installing…"); mark("problems", item.id, undefined)
        SetHub.sh("sh " + tool + " install " + SetHub.quote(f[2]) + " " + SetHub.quote(item.name), (o, code) => {
            pg.mark("busy", item.id, undefined)
            const got = o.split("\n").filter(l => l.startsWith("installed: ")).map(l => l.slice(11))
            if (code !== 0 || !got.length) { pg.mark("problems", item.id, (o.match(/error: (.*)/) ?? [, "It could not be installed."])[1]); return }
            pg.load()
            // a file can hold a few themes (light and dark, say): use the one named most like the file
            const base = f[1].toLowerCase().replace(/\.(tar.*|tgz|txz|zip|7z)$/, "").replace(/^\d+-/, "")
            const plain = got.filter(t => !/-(dark|light|night)$/i.test(t))
            pg.use(got.find(t => t.toLowerCase() === base) ?? plain.find(t => base.includes(t.toLowerCase()) || t.toLowerCase().includes(base)) ?? plain[0] ?? got[0])
        })
    }
    function short(n: int): string { return n >= 1e6 ? (n / 1e6).toFixed(1) + "M" : n >= 1e3 ? Math.round(n / 1e3) + "k" : String(n) }

    Component.onCompleted: { load(); fetch(false) }

    SetTitle { text: "Icons" }
    SetGroup {
        SetRow {
            text: "Icons in use"; hint: pg.applying ? "Switching to " + pg.applying + "… the taskbar comes back in a moment" : pg.inUse
            glyph: "shapes"
        }
        SetPick {
            text: "Icon themes on this computer"; hint: pg.installed.length + " installed"
            options: pg.installed.map(t => [t, t])
            value: pg.inUse; none: pg.inUse
            onPicked: v => pg.use(v)
        }
    }

    SetGroup {
        heading: "Get more from gnome-look.org"
        SetRow {
            text: "Show"
            SetChoice {
                options: [["down", "Most downloaded"], ["high", "Best rated"], ["new", "Newest"]]
                value: pg.sort
                onPicked: v => { pg.sort = v; pg.fetch(false) }
            }
        }
        Item {
            Layout.fillWidth: true; implicitHeight: 56
            SetField { id: search; anchors { left: parent.left; right: go.left; leftMargin: 18; rightMargin: 8; verticalCenter: parent.verticalCenter } placeholder: "Search icon themes"; onAccepted: pg.fetch(false) }
            SetButton { id: go; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } text: "Search"; onClicked: pg.fetch(false) }
        }
    }

    SetNote {
        visible: pg.storeState === "error"
        text: "gnome-look.org could not be reached. Check that you are online, then try again."
    }
    SetButton { visible: pg.storeState === "error"; text: "Try again"; onClicked: pg.fetch(pg.store.length > 0) }

    // the themes, two to a line
    GridLayout {
        Layout.fillWidth: true
        columns: width > 620 ? 2 : 1
        columnSpacing: 12; rowSpacing: 12
        Repeater {
            model: pg.store
            Rectangle {
                id: card
                required property var modelData
                readonly property var it: modelData
                readonly property string doing: pg.busy[it.id] ?? ""
                readonly property string problem: pg.problems[it.id] ?? ""
                readonly property int pickedFile: pg.chosen[it.id] ?? (it.files[0]?.[0] ?? 0)
                Layout.fillWidth: true
                Layout.preferredWidth: 100      // equal columns, however long a theme's list of versions is
                Layout.alignment: Qt.AlignTop
                property bool allFiles: false
                implicitHeight: info.implicitHeight + 172
                radius: 18; color: Theme.tone("white"); border { width: 1; color: Theme.tone("#e0e0e5") }
                clip: true
                Rectangle {
                    id: shot
                    x: 1; y: 1; width: parent.width - 2; height: 150; radius: 17; color: Theme.tone("#f0f0f3")
                    Image {
                        anchors { fill: parent; margins: 10 }
                        source: card.it.pic; asynchronous: true; cache: true
                        fillMode: Image.PreserveAspectFit; sourceSize.height: 300
                        opacity: status === Image.Ready ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.slow } }
                    }
                }
                ColumnLayout {
                    id: info
                    anchors { left: parent.left; right: parent.right; top: shot.bottom; margins: 14 }
                    spacing: 6
                    Label { Layout.fillWidth: true; text: card.it.name; font.weight: Font.DemiBold; font.pixelSize: 15 }
                    Label { Layout.fillWidth: true; text: pg.short(card.it.downloads) + " downloads · by " + card.it.by; color: Theme.muted; font.pixelSize: 12 }
                    // themes with a few versions (colours, light and dark): pick one
                    Flow {
                        visible: card.it.files.length > 1
                        Layout.fillWidth: true; Layout.preferredWidth: 0; spacing: 6
                        Repeater {
                            model: card.allFiles ? card.it.files : card.it.files.slice(0, 4)
                            SetButton {
                                required property var modelData
                                text: modelData[1].replace(/\.(tar.*|tgz|txz|zip|7z)$/i, "").replace(/^\d+-/, "")
                                strong: card.pickedFile === modelData[0]
                                onClicked: pg.mark("chosen", card.it.id, modelData[0])
                            }
                        }
                        SetButton {
                            visible: !card.allFiles && card.it.files.length > 4
                            text: "+" + (card.it.files.length - 4) + " more"
                            onClicked: card.allFiles = true
                        }
                    }
                    Label { visible: card.problem !== ""; Layout.fillWidth: true; text: card.problem; color: "#b3261e"; font.pixelSize: 12; wrapMode: Text.Wrap }
                    RowLayout {
                        Layout.fillWidth: true; Layout.topMargin: 2; spacing: 8
                        Label { Layout.fillWidth: true; visible: !card.it.files.length; text: "No download"; color: Theme.muted; font.pixelSize: 12 }
                        Item { Layout.fillWidth: card.it.files.length > 0 }
                        SetButton { text: "Page"; onClicked: Qt.openUrlExternally(card.it.page) }
                        SetButton {
                            visible: card.it.files.length > 0
                            text: card.doing || "Get and use"
                            strong: true; enabled: !card.doing
                            onClicked: pg.install(card.it)
                        }
                    }
                }
            }
        }
    }
    SetNote { visible: pg.storeState === "loading"; text: "Loading from gnome-look.org…" }
    SetButton { visible: pg.more && pg.storeState === ""; Layout.alignment: Qt.AlignHCenter; text: "Show more"; onClicked: { pg.pageNo++; pg.fetch(true) } }
    SetNote { text: "Icon themes from gnome-look.org are made by its community. LoDE puts them in ~/.local/share/icons, and removing a folder there removes the theme. In dark mode, apps get a theme's dark version when it has one." }
}
