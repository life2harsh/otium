import QtQuick
import Quickshell.Widgets

Item {
    id: root
    property var entries: []
    property int index: 0
    property bool open: false
    property bool lit: true
    property real veil: 0
    readonly property var game: entries[index] ?? null
    readonly property int across: Math.max(1, Math.floor(list.width / cell))
    readonly property int cell: 342
    readonly property int unit: 240
    readonly property real edge: width - Theme.panel - list.x
    readonly property var rows: {
        const out = []
        entries.forEach((e, i) => {
            const last = out[out.length - 1], fresh = e.group !== entries[i - 1]?.group
            if (fresh || last.many === across) out.push({ head: fresh ? e.group : "", from: i, many: 1 }); else last.many++
        })
        return out
    }
    readonly property int line: Math.max(0, rows.findIndex(r => index < r.from + r.many))
    signal used()
    function step(by) {
        if (!entries[index + by]) return false
        index += by
        return true
    }
    function move(what) {
        const row = rows[line], to = rows[line + (what === "up" ? -1 : 1)], col = index - row?.from
        if (!row || what === "left" && col === 0 || what === "right" && col === row.many - 1) return false
        if (what === "left" || what === "right") return step(what === "left" ? -1 : 1)
        if (!to || what !== "up" && what !== "down") return false
        index = to.from + Math.min(col, to.many - 1)
        return true
    }
    function scroll() {
        if (!roll.running) roll.value = list.contentY
        const top = line * unit, most = Math.max(0, rows.length * unit - list.height)
        roll.aim = Math.max(0, Math.min(most, Math.max(Math.min(roll.aim, top), top + unit - list.height)))
        roll.wake()
    }
    function land() { cols.settle(); lines.settle(); scroll(); roll.settle() }
    onLineChanged: scroll()
    onEntriesChanged: { index = Math.max(0, Math.min(index, entries.length - 1)); scroll() }
    onOpenChanged: if (open) land()
    Glide { id: cols; aim: root.index - (root.rows[root.line]?.from ?? 0); pull: 210; damp: 0.9 }
    Glide { id: lines; aim: root.line; pull: 210; damp: 0.9 }
    Glide { id: roll; pull: 120; onValueChanged: list.contentY = value }
    ListView {
        id: list
        anchors { fill: parent; leftMargin: Theme.margin - 12; rightMargin: Theme.margin - 12; topMargin: 226; bottomMargin: 104 }
        model: root.rows.length
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: root.unit
        onMovementStarted: roll.stop()
        Rectangle {
            parent: list.contentItem
            z: 2
            width: 332
            height: 193
            x: cols.value * root.cell + 5
            y: lines.value * root.unit + 41
            visible: root.entries.length > 0
            opacity: (root.lit ? 1 : 0.35) * (x + width > root.edge ? 1 - root.veil : 1)
            radius: 17
            color: "transparent"
            border { width: 3; color: Theme.text }
        }
        delegate: Item {
            id: row
            required property int index
            readonly property var plan: root.rows[index] ?? ({ from: 0, many: 0 })
            width: list.width
            height: root.unit
            Text {
                x: 12
                y: 8
                text: row.plan.head ?? ""
                color: Theme.soft
                font { family: Theme.face; weight: Font.Medium; variableAxes: Theme.weigh(Font.Medium); pixelSize: 21 }
            }
            Repeater {
                model: row.plan.many
                ClippingRectangle {
                    id: frame
                    required property int index
                    readonly property int at: row.plan.from + index
                    x: index * root.cell + 12
                    y: 48
                    width: 318
                    height: 179
                    radius: 12
                    color: "#33000000"
                    opacity: x + width > root.edge ? 1 - root.veil : 1
                    Image {
                        anchors.fill: parent
                        source: Games.file(root.entries[frame.at]?.thumb)
                        sourceSize.width: 420
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                    TapHandler { onTapped: { if (root.index === frame.at) root.used(); else { root.index = frame.at; Sound.play("move") } } }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                }
            }
        }
    }
}
