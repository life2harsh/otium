import QtQuick
import Quickshell

Item {
    id: root
    property int sel: 0
    property string view: "home"
    property bool sheet: false
    property string mark: ""
    property string stay: ""
    property bool end: false
    property real bump: 0
    readonly property bool launching: Service.busy
    readonly property var chosen: launching ? Games.find(Service.game) : view === "shelf" ? library.mine : Games.row[sel] ?? null
    property string over: ""
    property string topic: "options"
    property bool sure: false
    readonly property var shot: library.shots.game
    readonly property var kept: Settings.still && Settings.wallpaper ? { id: "wall:" + Settings.wallpaper, wall: Settings.wallpaper } : null
    readonly property var paper: launching ? null : over === "wall" && browsed?.wall ? browsed : kept
    readonly property var aimed: launching ? null : over === "wall" ? picker.game : view === "shelf" && library.game?.id ? library.game : null
    onAimedChanged: if (aimed && aimed.id !== browsed?.id) settled.restart(); else settled.stop()
    onBrowsedChanged: if (browsed && !browsed.wall && !paper) Store.scene(browsed)
    Timer { id: settled; interval: 220; onTriggered: root.browsed = root.aimed }
    ColorQuantizer { id: paint; source: Games.file(root.paper?.wall); depth: 0; rescaleSize: 32 }
    readonly property var shown: launching ? chosen : view === "shelf" ? browsed : Games.find(stay) ?? Games.row[Math.min(sel, Games.row.length - 1)] ?? null
    readonly property int slot: shown ? Games.row.findIndex(g => g.id === shown.id) : -1
    property var browsed: null
    property var card: null
    readonly property var tint: paper && paint.colors.length ? [Math.max(0, paint.colors[0].hsvHue), paint.colors[0].hsvSaturation] : Games.look(shown).tint
    readonly property bool more: Games.all.length > 0 || Store.idle.length > 0
    readonly property bool quiet: view === "home" && !launching
    property color glow: Theme.dusk(tint, 0.13)
    Behavior on glow { ColorAnimation { duration: Theme.smooth * 1.3; easing.type: Easing.OutQuad } }
    onSlotChanged: if (slot >= 0) art.aim = slot
    Timer { id: rebound; interval: 70; onTriggered: root.bump = 0 }

    Glide { id: spot; aim: root.sel + root.bump; pull: 190; damp: 0.86 }
    Glide { id: words; aim: root.sel; pull: 95 }
    Glide { id: art; pull: 52 }
    Glide { id: depth; aim: root.view === "shelf" && !root.launching ? 1 : 0; pull: 120 }
    Glide { id: away; aim: root.launching ? 1 : 0; pull: 42 }
    Glide { id: pick; aim: root.over === "wall" ? 1 : 0; pull: 120 }
    Glide { id: look; aim: root.over === "shot" ? 1 : 0; pull: 150 }
    readonly property real deep: Math.min(1, Math.max(depth.value, pick.value))
    Glide { id: side; aim: root.sheet && !root.launching ? 1 : 0; pull: 170 }
    Glide { id: dawn; aim: Service.up ? 1 : 0; pull: 16 }
    Glide { id: rise; aim: Service.up && !Service.waiting ? 1 : 0; pull: 34 }
    readonly property real home: rise.value * Math.pow(1 - deep, 2) * Math.pow(1 - Math.min(1, away.value), 2)

    readonly property var place: ({ room: library.room, heads: library.heads, browsing: library.browsing, query: library.query, game: library.game?.name, card: card?.name, notes: cardNotes, rows: panel.rows.map(x => x.label), jobs: Store.jobs, tint: tint })
    function type(key) { library.type(key) }
    function play(id = chosen?.id) {
        if (!Games.find(id) || Service.busy) return
        const at = Games.row.findIndex(g => g.id === id)
        if (at >= 0) sel = at
        Sound.play("launch")
        Service.play(id)
    }
    function go(where) { Sound.play(where === "home" ? "back" : "select"); if (where === "shelf") browsed = library.game; view = where }
    readonly property var job: card ? Store.jobs[card.appid] : null
    readonly property var facts: card ? Store.checks[card.appid] : null
    readonly property bool parting: !!victim && Store.parting?.id === victim.id
    property var victim: null
    readonly property var victimRows: parting && Store.parting?.state !== "failed" ? [
        ...(victim.source === "steam" ? [{ label: "Show Steam", press: () => Service.send("steam") }] : []),
        { label: "Close", press: () => sheet = false }
    ] : [
        { label: "Keep", press: () => sheet = false },
        { label: "Uninstall", press: () => { panel.index = 0; Store.remove(victim) } }
    ]
    readonly property var victimNotes: !parting ? ["Frees " + (Store.weight?.size ?? "")] : Store.parting?.state === "failed" ? [Store.cap(Store.parting.reason)]
        : [victim.source === "steam" ? "Confirm in Steam" : "Moving to trash"]
    function doom() { victim = chosen; panel.index = 0; if (Store.parting?.state === "failed") Store.parting = null; topic = "remove" }
    Connections { target: Games; function onAllChanged() { if (root.sheet && root.topic === "remove" && !Games.find(root.victim.id)) root.sheet = false } }
    function show(what) { sure = false; if (what === "options") Store.weigh(chosen?.coming ? "" : chosen?.id); topic = what; Sound.play("select"); sheet = true }
    function choose() {
        sheet = false
        Shots.browse()
        picker.index = Math.max(0, picker.entries.findIndex(e => e.wall === Settings.wallpaper))
        over = "wall"
    }
    function leave() { over = ""; browsed = view === "shelf" ? library.game : null }
    readonly property var shotRows: sure ? [
        { label: "Keep", press: () => sheet = false },
        { label: "Move to trash", press: () => { sheet = false; Shots.run("trash", shot.path) } }
    ] : [
        { label: "Copy", press: () => { sheet = false; Shots.run("copy", shot.path) } },
        { label: "Use as background", press: () => { sheet = false; Settings.paper(shot.path, true); leave() } },
        { label: "Show in folder", press: () => { sheet = false; Shots.run("show", shot.path) } },
        { label: "Delete", press: () => { panel.index = 0; sure = true } },
        { label: "Close", press: () => sheet = false }
    ]
    readonly property var optionRows: [
        { label: "Background", choice: Settings.still ? "Wallpaper" : "Selected game", turn: () => Settings.wallpaper ? Settings.still = !Settings.still : choose() },
        { label: "Choose wallpaper", press: choose },
        { label: "Music", level: Settings.music, turn: d => Settings.music = d },
        { label: "Sounds", level: Settings.sounds, turn: d => Settings.sounds = d },
        { label: "Sound style", choice: Sound.styles[Settings.style], turn: d => Settings.style = (Settings.style + d + Sound.styles.length) % Sound.styles.length },
        { label: "Mute everything", on: Settings.muted, press: () => Settings.muted = !Settings.muted },
        { label: "Reduce motion", on: Settings.calm, press: () => Settings.calm = !Settings.calm },
        ...(chosen && !chosen.coming ? [{ label: "Finished this game", on: Settings.finished.includes(chosen.id), press: () => Settings.finish(chosen.id) }] : []),
        ...(chosen && (Store.weight?.id === chosen.id || Store.parting?.id === chosen.id) ? [{ label: "Uninstall", press: doom }] : []),
        { label: "Back to work", press: () => Service.send("toggle") }
    ]
    readonly property bool ready: !!card && !!Games.find(card.id)
    readonly property bool going: !!job && job.state !== "failed"
    readonly property var cardRows: [
        ready ? { label: "Play", press: () => play(card.id) }
            : going ? { label: "Show Steam", press: () => Service.send("steam") }
            : facts?.state === "failed" ? { label: "Check again", press: () => Store.check(card.appid) }
            : { label: "Install", press: () => Store.install(card.appid) },
        ...(ready || going ? [] : [{ label: "See it in Steam", press: () => Service.send("store " + card.appid) }]),
        { label: "Close", press: () => sheet = false }
    ]
    readonly property var cardNotes: !card ? [] : ready ? ["Ready to play"] : going ? [Store.progress(card.appid)] : [
        Store.progress(card.appid),
        Store.checking ? "Checking the size" : facts?.state === "failed" ? Store.cap(facts.reason)
            : facts?.free_gb !== undefined ? (facts.need_gb ? "About " + facts.need_gb + " GB" : "Size not listed") + ", " + facts.free_gb + " GB free" : "",
        Store.runs(facts?.runs ? facts : card),
        card.reason
    ].filter(n => n)
    function detail(game) { card = game; Store.check(game.appid); show("game") }
    onChosenChanged: if (chosen?.coming) Store.scene(chosen)
    function answer(said) {
        if (said === "home") go("home")
        else if (said === "play") play()
        else if (said === "page") { Sound.play("select"); Service.send("store " + library.game.appid) }
        else if (said === "card") detail(library.game)
        else if (said === "shot") { Sound.play("select"); over = "shot" }
        else Sound.play(said)
    }
    readonly property var hints: launching ? [...(slow.shown ? [["steam", "Show Steam"]] : []), ["back", "Back to work"]]
        : over ? [["go", over === "wall" ? "Use this" : "Actions"], ["back", "Back"]]
        : view === "shelf" ? [...(library.game || library.heads ? [["go", library.deed]] : []), ...(library.room === 1 ? [["search", "Search"]] : []),
            ["next", library.names[(library.room + 1) % library.names.length]], ["options", "Options"], ["back", "Back"]]
        : [...(chosen ? more ? [["library", "Library"]] : [] : more ? [["go", "Open library"]] : []), ["options", "Options"], ["back", "Back to work"]]
    function act(what) {
        if (!Service.awake) return
        if (launching) {
            if (what === "back") Service.send("toggle")
            if ((what === "steam" || what === "library") && slow.shown) Service.send("steam")
            return
        }
        if (Service.phase === "failed") Service.phase = "idle"
        stay = ""
        if (sheet) { if (what === "back" || what === "options") { Sound.play("back"); sheet = false } else panel.act(what); return }
        if (over) {
            if (what === "back") { Sound.play("back"); return leave() }
            if (what === "go" && over === "wall") { if (picker.game) Settings.paper(picker.game.wall, true); Sound.play("select"); return leave() }
            if (what === "go" || what === "options" && over === "shot") return show("shot")
            return Sound.play((over === "wall" ? picker.move(what) : what === "left" || what === "right" ? library.shots.step(what === "left" ? -1 : 1) : false) ? "move" : "edge")
        }
        if (what === "options") return show("options")
        if (view === "shelf") return answer(library.act(what))
        const last = Games.row.length - (more ? 0 : 1)
        if (what === "back") Service.send("toggle")
        else if (what === "library") { const at = Games.all.findIndex(g => g.id === chosen?.id); library.enter(at < 0 ? Math.max(0, Math.min(sel, Games.all.length - 1)) : at); go("shelf") }
        else if (what === "go") chosen?.coming ? detail(chosen) : chosen ? play() : more && act("library")
        else if (what === "left" || what === "right") {
            const next = sel + (what === "left" ? -1 : 1)
            if (next < 0 || next > last) { bump = next < 0 ? -0.16 : 0.16; rebound.restart(); return Sound.play("edge") }
            sel = next
            Sound.play("move")
        }
    }
    function arrive(unlocked) {
        sel = 0
        mark = ""
        stay = ""
        view = "home"
        sheet = false
        over = ""
        library.enter(0)
        for (const g of [spot, words, art, pick, look, depth, away, side]) g.settle()
        if (unlocked) dawn.settle()
        else { dawn.from(0); hero.restart(); Sound.play("open") }
        rise.from(0)
    }
    Component.onCompleted: if (Service.up) arrive(false)
    Connections {
        target: Service
        function onOpened(unlocked) { root.arrive(unlocked) }
        function onQueued() { root.arrive(true); rise.settle(); hero.restart(); Sound.play("open") }
    }
    Connections { target: Pad; function onAction(what) { root.act(what) } }
    Connections {
        target: Games
        function onRowChanged() {
            const at = Games.row.findIndex(g => g.id === root.mark)
            root.stay = ""
            if (!Games.all.length && !root.browsed?.wall) root.browsed = null
            root.sel = root.end ? Games.row.length : at < 0 ? Math.min(root.sel, Math.max(0, Games.row.length - 1)) : at
            library.index = Math.min(library.index, Math.max(0, Games.all.length - 1))
        }
    }
    onSelChanged: { mark = Games.row[sel]?.id ?? ""; end = more && sel > 0 && sel === Games.row.length }
    Connections {
        target: Service
        function onPhaseChanged() {
            if (Service.busy) { root.sheet = false; root.over = ""; return }
            root.mark = Service.game
            root.sel = Math.max(0, Games.row.findIndex(g => g.id === root.mark))
            root.mark = Service.game
            root.stay = Service.game
            root.view = "home"
        }
    }
    focus: true
    Keys.onPressed: e => {
        const what = { [Qt.Key_Return]: "go", [Qt.Key_Enter]: "go", [Qt.Key_Space]: "go", [Qt.Key_Left]: "left", [Qt.Key_Right]: "right", [Qt.Key_Up]: "up",
                       [Qt.Key_Down]: "down", [Qt.Key_Escape]: "back", [Qt.Key_Backspace]: "back", [Qt.Key_L]: "library", [Qt.Key_O]: "options", [Qt.Key_S]: "steam",
                       [Qt.Key_Tab]: "next", [Qt.Key_PageDown]: "next", [Qt.Key_Backtab]: "prev", [Qt.Key_PageUp]: "prev", [Qt.Key_Slash]: "search" }[e.key]
        if (view === "shelf" && library.typing && !sheet && !launching && Service.awake) {
            const text = /^[\w '&:.!-]$/.test(e.text) && !(e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) && (e.key !== Qt.Key_Space || library.query)
            if (text || e.key === Qt.Key_Backspace && library.query) {
                e.accepted = true
                Pad.kind = "keys"
                return library.type(text ? e.text : "Delete")
            }
        }
        if (!what) return
        e.accepted = true
        Pad.kind = "keys"
        if (!e.isAutoRepeat || ["left", "right", "up", "down"].includes(what)) act(what)
    }

    Rectangle { anchors.fill: parent; color: root.glow }
    Item {
        anchors.fill: parent
        Hero { id: hero; anchors.fill: parent; at: art.value; guest: root.paper ?? (root.slot < 0 || root.view === "shelf" ? root.shown : null); moving: Service.awake; push: away.value }
        Rectangle {
            y: 400
            width: parent.width
            height: 471
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.alpha(root.glow, 0) }
                GradientStop { position: 0.55; color: Qt.alpha(root.glow, 0.62) }
                GradientStop { position: 1; color: root.glow }
            }
        }
        Rectangle {
            width: parent.width
            height: 210
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.alpha(root.glow, 0.62) }
                GradientStop { position: 1; color: Qt.alpha(root.glow, 0) }
            }
        }
        Rectangle { y: 870; width: parent.width; height: parent.height - y; color: root.glow }
        Rectangle {
            width: parent.width * 0.62
            height: parent.height
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.alpha(root.glow, 0.96) }
                GradientStop { position: 0.2; color: Qt.alpha(root.glow, 0.84) }
                GradientStop { position: 0.55; color: Qt.alpha(root.glow, 0.36) }
                GradientStop { position: 1; color: Qt.alpha(root.glow, 0) }
            }
        }
        Rectangle {
            anchors.fill: parent
            color: root.glow
            opacity: 1 - Math.min(1, dawn.value) * (1 - Math.max(depth.value * 0.86 * (1 - pick.value), pick.value * 0.5, away.value * 0.5, side.value * 0.4, root.paper ? 0.5 * (paint.colors[0]?.hsvValue ?? 0.5) : 0))
        }
    }

    component Face: Logo {
        property real near: 0
        centred: root.launching
        x: (Theme.margin + 90 * (1 - near) * (1 - away.value)) * (1 - away.value) + (root.width - width) / 2 * away.value
        y: (528 - height) * (1 - away.value) + ((root.height - height) / 2 - 40) * away.value
        scale: 1 + 0.15 * away.value
        opacity: Math.min(1, dawn.value) * Math.max(0, near) * (1 - Theme.soften(root.deep * 2))
        visible: opacity > 0.002
    }
    Repeater {
        model: ScriptModel { values: Games.row; objectProp: "id" }
        Face {
            required property var modelData
            required property int index
            game: modelData
            near: root.launching && root.slot !== index || root.stay && root.slot < 0 ? 0 : 1 - Theme.soften(Math.abs(index - words.value) * 1.9)
        }
    }
    Face { game: root.slot < 0 && (root.launching || root.stay) ? root.shown : null; near: game ? 1 : 0 }

    Row {
        x: Theme.margin
        y: 562
        spacing: 28
        readonly property int near: Math.round(words.value)
        readonly property real clear: 1 - Theme.soften(Math.abs(words.value - near) * 2.2)
        id: line
        readonly property var game: Games.row[near] ?? null
        opacity: root.home * Theme.soften(Games.row.length - words.value)
        visible: opacity > 0.002
        Rectangle {
            width: label.width + 56
            height: 64
            radius: 32
            color: Theme.text
            Row {
                id: label
                anchors.centerIn: parent
                spacing: 14
                Glyph { action: "go"; ink: Theme.ink; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: line.game?.coming ? "Details" : "Play"
                    color: Theme.ink
                    font { family: Theme.face; weight: Font.Bold; variableAxes: Theme.weigh(Font.Bold); pixelSize: 26 }
                }
            }
            TapHandler { onTapped: root.act("go") }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Service.phase === "failed" ? Service.title + " didn't start: " + Service.reason : line.game?.coming ? Store.progress(line.game.appid) : Games.when(line.game)
            opacity: line.clear
            color: Service.phase === "failed" ? Theme.warn : Theme.text
            font { family: Theme.face; weight: Font.Medium; variableAxes: Theme.weigh(Font.Medium); pixelSize: 24 }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            opacity: line.clear
            visible: !!line.game?.fps && Service.phase !== "failed"
            text: "Runs at " + Math.round(line.game?.fps ?? 0) + " FPS"
            color: Theme.soft
            font { family: Theme.face; weight: Font.Medium; variableAxes: Theme.weigh(Font.Medium); pixelSize: 24 }
        }
    }

    Reel {
        at: spot.value
        more: root.more
        glow: root.glow
        opacity: root.home
        visible: opacity > 0.002
        y: root.height - 80 - height + 110 * (1 - Math.min(1, root.home))
        onPicked: index => {
            if (root.sel === index) return root.act("go")
            root.stay = ""
            root.sel = index
            if (index === Games.row.length) root.act("library"); else Sound.play("move")
        }
    }

    Library {
        id: library
        anchors.fill: parent
        depth: depth.value * (1 - pick.value)
        warm: Service.up && dawn.value < 0.7
        open: root.view === "shelf" && !root.launching && !root.over
        veil: Math.min(1, side.value)
        onUsed: if (Service.awake && !root.sheet) root.answer(library.pick())
    }
    Item {
        anchors.fill: parent
        enabled: root.over === "wall"
        opacity: Theme.soften(pick.value)
        visible: opacity > 0.002
        Heading { title: "Background"; note: picker.game?.name ?? "" }
        Gallery {
            id: picker
            anchors.fill: parent
            entries: Object.entries(Games.art).filter(([id, a]) => a.hero && (Games.find(id) || Store.owned.some(g => g.id === id)))
                .map(([id, a]) => ({ id: "wall:" + a.hero, wall: a.hero, thumb: a.hero, name: a.key[0], group: "Your games" })).sort((a, b) => a.name.localeCompare(b.name)).concat(Shots.pictures)
            open: root.over === "wall"
            onUsed: root.act("go")
        }
    }
    Item {
        anchors.fill: parent
        enabled: root.over === "shot"
        opacity: Math.min(1, look.value)
        visible: opacity > 0.002
        Rectangle { anchors.fill: parent; color: "black" }
        MouseArea { anchors.fill: parent; onClicked: e => root.act(e.x < width / 2 ? "left" : "right"); onWheel: e => root.act(e.angleDelta.y > 0 ? "left" : "right") }
        Image { anchors.fill: parent; source: Games.file(root.shot?.thumb); fillMode: Image.PreserveAspectFit; asynchronous: true; visible: full.status !== Image.Ready }
        Image { id: full; anchors.fill: parent; source: look.value > 0 ? Games.file(root.shot?.path) : ""; sourceSize.height: 1080; fillMode: Image.PreserveAspectFit; asynchronous: true }
        Rectangle {
            y: parent.height - height
            width: parent.width
            height: 200
            gradient: Gradient {
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 1; color: "#D9000000" }
            }
        }
        Text {
            x: Theme.margin
            anchors { bottom: parent.bottom; bottomMargin: 46 }
            text: Shots.said || (root.shot?.name ?? "")
            color: Theme.text
            font { family: Theme.face; weight: Font.Medium; variableAxes: Theme.weigh(Font.Medium); pixelSize: 23 }
        }
    }
    Connections { target: Shots; function onAllChanged() { if (root.over === "shot" && !Shots.all.length) root.leave() } }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height / 2 + 200
        spacing: 26
        opacity: Theme.soften(away.value * 1.6 - 0.6)
        visible: opacity > 0.002
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Starting " + Service.title
            color: Theme.text
            font { family: Theme.face; weight: Font.Medium; variableAxes: Theme.weigh(Font.Medium); pixelSize: 27 }
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 260
            height: 4
            radius: 2
            color: Qt.alpha(Theme.text, 0.2)
            Rectangle {
                id: runner
                width: 70
                height: 4
                radius: 2
                SequentialAnimation on x {
                    running: Service.phase === "starting" && Service.awake
                    loops: Animation.Infinite
                    NumberAnimation { from: 0; to: 190; duration: 1500; easing.type: Easing.InOutSine }
                    NumberAnimation { from: 190; to: 0; duration: 1500; easing.type: Easing.InOutSine }
                }
            }
        }
    }
    Timer {
        id: slow
        property bool shown: false
        interval: 12000
        running: Service.phase === "starting" && Service.awake && root.chosen?.source === "steam"
        onRunningChanged: shown = false
        onTriggered: shown = true
    }

    Row {
        anchors { right: parent.right; rightMargin: Theme.margin; bottom: parent.bottom; bottomMargin: 40 }
        spacing: 40
        opacity: rise.value * (1 - side.value)
        Repeater {
            model: root.hints
            Hint { required property var modelData; action: modelData[0]; label: modelData[1]; onUsed: root.act(action) }
        }
    }
    Text {
        anchors { right: parent.right; rightMargin: Theme.margin; top: parent.top; topMargin: 72 }
        text: Qt.formatTime(clock.date, "h:mm ap")
        color: Theme.text
        opacity: 0.92 * Math.min(1, dawn.value) * (1 - away.value) * (1 - side.value) * (1 - Math.min(1, look.value))
        font { family: Theme.face; weight: Font.DemiBold; variableAxes: Theme.weigh(Font.DemiBold); pixelSize: 28; features: ({ "tnum": 1 }) }
        SystemClock { id: clock; enabled: Service.awake; precision: SystemClock.Minutes }
    }
    Column {
        anchors.centerIn: parent
        visible: Games.loaded && Games.row.length === 0 && root.view === "home"
        spacing: 14
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "No games here yet"
            color: Theme.text
            font { family: Theme.face; weight: Font.ExtraBold; variableAxes: Theme.weigh(Font.ExtraBold); pixelSize: 52 }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Install one in Steam"
            color: Theme.soft
            font { family: Theme.face; weight: Font.Medium; variableAxes: Theme.weigh(Font.Medium); pixelSize: 24 }
        }
    }
    MouseArea { anchors.fill: parent; enabled: panel.open; hoverEnabled: true; onClicked: root.act("back"); onWheel: {} }
    Sheet {
        id: panel
        open: root.sheet && !root.launching
        slide: side.value
        title: root.topic === "game" ? root.card?.name ?? "" : root.topic === "remove" ? "Uninstall " + (root.victim?.name ?? "") + "?" : root.topic === "shot" ? root.sure ? "Delete this screenshot?" : root.shot?.name ?? "" : "Options"
        notes: root.topic === "game" ? root.cardNotes : root.topic === "remove" ? root.victimNotes : []
        rows: root.topic === "game" ? root.cardRows : root.topic === "remove" ? root.victimRows : root.topic === "shot" ? root.shotRows : root.optionRows
        tint: root.tint
        onClose: root.act("back")
    }
}
