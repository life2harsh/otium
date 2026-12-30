import QtQuick

Item {
    id: root
    property var entries: []
    property int index: 0
    property bool open: false
    property real veil: 0
    property var lines: () => []
    readonly property var game: entries[index]?.head ? null : entries[index] ?? null
    readonly property int unit: 58
    property var seen: null
    signal used()
    function land(from, step) {
        let at = from
        while (entries[at]?.head) at += step
        return entries[at] ? at : -1
    }
    function move(what) {
        const next = land(index + (what === "up" ? -1 : 1), what === "up" ? -1 : 1)
        if (next < 0) return false
        index = next
        return true
    }
    function jump(step) {
        const letter = i => entries[i]?.name[0].toUpperCase()
        let at = index + step
        while (entries[at] && letter(at) === letter(index)) at += step
        if (!entries[at]) return false
        while (step < 0 && entries[at - 1] && letter(at - 1) === letter(at)) at--
        index = at
        return true
    }
    function follow() {
        const top = index * unit, low = top + unit * 2 - list.height, most = Math.max(0, entries.length * unit - list.height)
        roll.aim = Math.max(0, Math.min(most, Math.max(low, Math.min(roll.aim, top - unit))))
    }
    function reset() { index = Math.max(0, land(0, 1)); follow(); roll.settle(); ring.settle() }
    onIndexChanged: { follow(); rest.restart() }
    onEntriesChanged: { if (!entries[index] || entries[index].head) index = Math.max(0, land(0, 1)); follow(); rest.restart() }
    onOpenChanged: if (open) { ring.settle(); follow(); roll.settle(); rest.restart() }
    Timer { id: rest; interval: 140; onTriggered: { root.seen = root.game; if (root.open) Store.want([root.game, root.entries[root.index + 1], root.entries[root.index - 1]].filter(g => g?.id)) } }
    Glide { id: ring; aim: root.index; pull: 210; damp: 0.9 }
    Glide { id: roll; pull: 130 }

    Item {
        id: list
        width: 900
        height: parent.height
        clip: true
        Rectangle {
            y: ring.value * root.unit - roll.value
            width: parent.width
            height: root.unit
            radius: 16
            visible: !!root.game
            color: Qt.alpha(Theme.text, 0.13)
        }
        Repeater {
            model: Math.min(Math.max(0, root.entries.length), Math.max(0, Math.ceil(list.height / root.unit) + 2))
            Item {
                id: row
                required property int index
                readonly property int many: Math.min(root.entries.length, Math.ceil(list.height / root.unit) + 2)
                readonly property int first: Math.max(0, Math.min(root.entries.length - many, Math.floor(roll.value / root.unit)))
                readonly property int at: first + ((index - first) % many + many) % many
                readonly property var entry: root.entries[at] ?? ({})
                readonly property bool on: root.index === at
                y: at * root.unit - roll.value
                width: list.width
                height: root.unit
                Text {
                    anchors { left: parent.left; leftMargin: 24; right: side.left; rightMargin: 24; verticalCenter: parent.verticalCenter; verticalCenterOffset: row.entry.head ? 8 : 0 }
                    text: row.entry.head ?? row.entry.name ?? ""
                    elide: Text.ElideRight
                    color: row.on ? Theme.text : Theme.soft
                    opacity: row.entry.head ? 0.75 : 1
                    font { family: Theme.face; weight: row.entry.head ? Font.Medium : Font.DemiBold; variableAxes: Theme.weigh(row.entry.head ? Font.Medium : Font.DemiBold); pixelSize: row.entry.head ? 21 : 27 }
                }
                Text {
                    id: side
                    anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter; verticalCenterOffset: row.entry.head ? 8 : 0 }
                    readonly property var job: Store.jobs[row.entry.appid]
                    text: row.entry.side ?? (row.entry.price ? Store.money(row.entry.price) : job?.state === "downloading" && !row.on ? job.percent + "%" : "")
                    color: row.on ? Theme.text : Theme.soft
                    opacity: row.entry.head ? 0.75 : 1
                    font { family: Theme.face; weight: Font.Medium; variableAxes: Theme.weigh(Font.Medium); pixelSize: row.entry.head ? 21 : 25; features: ({ "tnum": 1 }) }
                }
                TapHandler { enabled: !row.entry.head; onTapped: { if (row.on) root.used(); else { root.index = row.at; Sound.play("move") } } }
                HoverHandler { enabled: !row.entry.head; cursorShape: Qt.PointingHandCursor }
            }
        }
        WheelHandler { onWheel: e => { if (root.move(e.angleDelta.y > 0 ? "up" : "down")) Sound.play("move") } }
    }
    Item {
        id: side
        x: 980 + 60 * root.veil
        width: parent.width - x
        height: parent.height
        property real shown: root.seen && root.seen.id === root.game?.id ? 1 : 0
        opacity: shown * (1 - root.veil)
        Behavior on shown { NumberAnimation { duration: Theme.quick } }
        Tile { id: poster; width: 270; game: root.seen }
        Column {
            anchors { left: poster.right; leftMargin: 40; right: parent.right }
            spacing: 16
            Repeater {
                model: root.seen ? root.lines(root.seen).filter(l => l) : []
                Text {
                    required property var modelData
                    required property int index
                    width: parent.width
                    wrapMode: Text.Wrap
                    text: modelData
                    color: index ? Theme.soft : Theme.text
                    font { family: Theme.face; weight: index ? Font.Medium : Font.Bold; variableAxes: Theme.weigh(index ? Font.Medium : Font.Bold); pixelSize: index ? 23 : 32 }
                }
            }
        }
    }
}
