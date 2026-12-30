import QtQuick

FocusScope {
    id: root
    property real depth: 0
    property bool warm: false
    property bool open: false
    property real veil: 0
    enabled: open
    property int room: 0
    property bool heads: false
    property bool browsing: false
    property string query: ""
    property alias index: shelf.index
    readonly property var names: ["Installed", "Not installed", "Deals", "Screenshots"]
    readonly property var all: ({ id: "", name: "Browse all " + Store.idle.length, plain: true })
    readonly property var found: {
        const words = query.toLowerCase().trim().split(/\s+/)
        return query.trim() ? Store.idle.filter(g => words.every(w => g.name.toLowerCase().includes(w))) : Store.idle
    }
    readonly property bool typing: open && room === 1 && browsing
    readonly property var here: room === 0 ? shelf : room === 2 ? deals : room === 3 ? shots : browsing ? list : picks
    readonly property alias shots: shots
    readonly property var game: here.game
    readonly property var mine: room === 0 ? shelf.game : null
    readonly property string deed: heads ? "Open" : room === 0 ? "Play" : room === 2 ? "Open in Steam" : room === 3 ? "View" : letters.open ? "Type" : game?.plain ? "Browse" : "Details"
    signal used()
    signal turned(int room)

    function enter(at) { shelf.index = at; room = 0; heads = false; leave(); Store.look() }
    function count(n) { return n + (n === 1 ? " game" : " games") }
    function leave() { browsing = false; letters.open = false; query = "" }
    function turn(step) {
        const next = room + step
        if (next < 0 || next >= names.length) return "edge"
        letters.open = false
        room = next
        return "move"
    }
    function browse() { browsing = true; list.reset(); return "select" }
    function type(key) {
        query = key === "Delete" ? query.slice(0, -1) : (query + (key === "Space" ? " " : key)).slice(0, 30)
        list.index = 0
    }
    function pick() {
        heads = false
        letters.open = false
        return !game ? "edge" : room === 0 ? "play" : room === 2 ? "page" : room === 3 ? "shot" : game.plain ? browse() : "card"
    }
    function press(key) { if (key === "Done") letters.open = false; else type(key) }
    function act(what) {
        if (what === "prev" || what === "next") { letters.open = false; room = (room + (what === "prev" ? names.length - 1 : 1)) % names.length; return "move" }
        if (what === "search") {
            const fresh = room !== 1 || !browsing
            room = 1
            heads = false
            if (fresh) browse()
            letters.open = Pad.kind !== "keys" && (fresh || !letters.open)
            return "select"
        }
        if (letters.open) {
            if (what === "back") { letters.open = false; return "back" }
            if (what === "go") { press(letters.keys[letters.at]); return "move" }
            return what === "library" ? "home" : letters.move(what) ? "move" : "edge"
        }
        if (what === "library") return "home"
        if (what === "back") {
            if (!typing) return "home"
            leave()
            return "back"
        }
        if (heads) {
            if (what === "left" || what === "right") return turn(what === "left" ? -1 : 1)
            if (what === "up") return "edge"
            heads = false
            return "move"
        }
        if (what === "go") return pick()
        if (here.lines ? what === "up" || what === "down" ? here.move(what) : room === 1 && here.jump(what === "left" ? -1 : 1) : here.move(what)) return "move"
        if (what !== "up") return "edge"
        heads = true
        return "move"
    }
    onRoomChanged: { if (room !== 1) leave(); if (room === 2) { Store.looking = true; Store.want(Store.offers) } if (room === 3) Shots.look() }
    onOpenChanged: if (open) Store.want(Store.best)
    Connections { target: Store; function onBestChanged() { if (root.open) Store.want(Store.best) } }

    opacity: Math.max(Theme.soften(depth * 1.4 - 0.4), warm ? 0.004 : 0)
    visible: opacity > 0
    transform: Translate { y: 90 * (1 - root.depth) }
    Glide { id: slide; aim: root.room; pull: 120 }
    Glide { id: deep; aim: root.browsing ? 1 : 0; pull: 150 }

    component Room: Item {
        property int spot
        property real shift: 0
        readonly property real away: spot - slide.value
        width: root.width
        height: root.height
        x: 220 * away
        opacity: 1 - Theme.soften(Math.abs(away) * 1.7)
        visible: opacity > 0.002
    }
    Row {
        id: tabs
        x: Theme.margin
        y: 58
        spacing: 40
        Repeater {
            id: labels
            model: root.names
            Text {
                required property string modelData
                required property int index
                text: modelData
                color: Theme.text
                opacity: 0.5 + 0.5 * Theme.soften(1 - Math.abs(index - slide.value))
                font { family: Theme.face; weight: Font.DemiBold; variableAxes: Theme.weigh(Font.DemiBold); pixelSize: 25 }
                TapHandler { onTapped: if (root.room !== index) { root.room = index; Sound.play("move") } }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
        }
    }
    Rectangle {
        readonly property int a: Math.max(0, Math.min(root.names.length - 2, Math.floor(slide.value)))
        readonly property var one: labels.count === root.names.length ? labels.itemAt(a) : null
        readonly property var two: labels.count === root.names.length ? labels.itemAt(a + 1) : null
        readonly property real part: slide.value - a
        x: Theme.margin + (two ? one.x + (two.x - one.x) * part : 0)
        y: 96
        width: two ? one.width + (two.width - one.width) * part : 0
        height: root.heads ? 5 : 3
        radius: 2
        color: Qt.alpha(Theme.text, root.heads ? 1 : 0.6)
    }

    Room {
        spot: 0
        Heading { title: shelf.game?.name ?? ""; note: shelf.game ? Games.when(shelf.game) + (Store.family.includes(shelf.game.id) ? ", shared by your family" : "") : "" }
        Shelf { id: shelf; anchors.fill: parent; games: Games.all; open: root.open; lit: !root.heads && root.room === 0; veil: root.veil; onUsed: root.used() }
    }
    Room {
        spot: 1
        Item {
            anchors.fill: parent
            opacity: 1 - Theme.soften(deep.value * 2)
            visible: opacity > 0.002
            Heading {
                veil: root.veil
                title: picks.game?.plain ? "Browse all" : picks.game?.name ?? (Store.trouble ? "No games to show" : "Nothing to install")
                note: picks.game?.plain ? count(Store.idle.length) : !picks.game ? Store.trouble : Store.progress(picks.game.appid) || picks.game.reason
            }
            Shelf { id: picks; anchors.fill: parent; hushed: true; games: Store.idle.length ? Store.best.concat([root.all]) : []; open: root.open && root.room === 1; lit: !root.heads; veil: root.veil; onUsed: root.used() }
        }
        Item {
            anchors.fill: parent
            opacity: Theme.soften(deep.value * 2 - 1)
            visible: opacity > 0.002
            Heading {
                title: root.query || (Pad.kind === "keys" ? "Type to search" : "Browse")
                faint: !root.query
                note: root.found.length ? count(root.found.length) : "No matches"
            }
            Ledger {
                id: list
                anchors { fill: parent; leftMargin: Theme.margin; rightMargin: Theme.margin; topMargin: 244; bottomMargin: letters.open ? 360 : 88 }
                entries: root.found
                open: root.typing
                veil: root.veil
                lines: g => [Store.progress(g.appid) || (g.minutes ? Games.when(g) : "Not played yet"), g.minutes >= 60 ? Math.round(g.minutes / 60) + (g.minutes < 90 ? " hour" : " hours") + " so far" : g.minutes ? g.minutes + (g.minutes === 1 ? " minute" : " minutes") + " so far" : "", Store.best.find(p => p.id === g.id)?.reason]
                onUsed: root.used()
            }
            Letters { id: letters; x: Theme.margin; y: 740; onTyped: key => { root.press(key); Sound.play("move") } }
        }
    }
    Room {
        spot: 2
        Heading {
            title: Store.offers.length ? "Deals" : Store.finding ? "Looking for deals" : Store.failed ? "Couldn't load deals" : "No deals right now"
            note: Store.finding ? (Store.offers.length ? "Looking for new deals" : "") : Store.failed ? Store.trouble || (Store.offers.length ? "Couldn't check for new deals" : "") : ""
        }
        Ledger {
            id: deals
            anchors { fill: parent; leftMargin: Theme.margin; rightMargin: Theme.margin; topMargin: 244; bottomMargin: 88 }
            entries: Store.offers
            open: root.open && root.room === 2
            veil: root.veil
            lines: g => [Store.money(g.price) + (g.discount ? ", " + g.discount + "% off" : ""), g.target_price && g.runs !== "heavy" ? "Wait for " + Store.money(g.target_price) : "", Store.runs(g), g.reason, Store.ends(g.ends)]
            onUsed: root.used()
        }
    }
    Room {
        spot: 3
        Heading { title: shots.game?.name ?? "No screenshots"; note: shots.game ? new Date(shots.game.time * 1000).toLocaleString(Qt.locale("en"), "d MMMM yyyy, h:mm ap") : "" }
        Gallery { id: shots; anchors.fill: parent; entries: Shots.all; open: root.open && root.room === 3; lit: !root.heads; veil: root.veil; onUsed: root.used() }
    }
    Text {
        x: Theme.margin
        anchors { bottom: parent.bottom; bottomMargin: 46 }
        readonly property var job: Store.active.filter(a => a != root.game?.appid).map(a => ({ name: Store.owned.find(g => g.appid == a)?.name, said: Store.progress(a) }))[0]
        text: Store.news || (job?.name ? job.name + ": " + job.said.charAt(0).toLowerCase() + job.said.slice(1) : "")
        color: Theme.soft
        opacity: 1 - root.veil
        font { family: Theme.face; weight: Font.Medium; variableAxes: Theme.weigh(Font.Medium); pixelSize: 22; features: ({ "tnum": 1 }) }
    }
}
