import QtQuick

FocusScope {
    id: root
    property var games: []
    property bool lit: true
    property bool hushed: false
    property bool open: false
    property real veil: 0
    readonly property real edge: width - Theme.panel - grid.x
    property alias index: grid.currentIndex
    readonly property var game: games[grid.currentIndex] ?? null
    readonly property int across: Math.floor(grid.width / grid.cellWidth)
    signal used()
    function move(what) {
        const step = ({ left: -1, right: 1, up: -across, down: across })[what], last = games.length - 1
        const row = Math.floor(index / across), next = what === "down" && row < Math.floor(last / across) ? Math.min(last, index + step) : index + step
        if (next < 0 || next > last || (Math.abs(step) === 1 && Math.floor(next / across) !== row)) return false
        index = next
        return true
    }
    readonly property int line: Math.floor(index / across)
    function scroll() {
        if (!roll.running) roll.value = grid.contentY
        const top = line * grid.cellHeight - 30, low = top + grid.cellHeight + 60 - grid.height
        roll.aim = Math.max(-24, Math.min(Math.max(roll.aim, low), top, Math.max(-24, grid.contentHeight + 24 - grid.height)))
        roll.wake()
    }
    onIndexChanged: scroll()
    onOpenChanged: if (open) { cols.settle(); lines.settle(); scroll(); roll.settle() }
    Glide { id: cols; aim: root.index % root.across; pull: 210; damp: 0.9 }
    Glide { id: lines; aim: root.line; pull: 210; damp: 0.9 }
    Glide { id: roll; pull: 120; onValueChanged: grid.contentY = value }
    GridView {
        id: grid
        anchors { fill: parent; leftMargin: Theme.margin - 16; rightMargin: Theme.margin - 16; topMargin: 230; bottomMargin: 104 }
        cellWidth: 217
        cellHeight: 318
        topMargin: 24
        bottomMargin: 24
        model: root.games
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        highlightFollowsCurrentItem: false
        cacheBuffer: 640
        onMovementStarted: roll.stop()
        Rectangle {
            parent: grid.contentItem
            z: 2
            width: 184 * 1.08 + 14
            height: 276 * 1.08 + 14
            x: cols.value * grid.cellWidth + (grid.cellWidth - width) / 2
            y: lines.value * grid.cellHeight + (grid.cellHeight - height) / 2
            visible: grid.count > 0
            opacity: (root.lit ? 1 : 0.35) * (x + width > root.edge ? 1 - root.veil : 1)
            radius: 21
            color: "transparent"
            border { width: 3; color: Theme.text }
        }
        delegate: Item {
            id: cell
            required property var modelData
            required property int index
            width: grid.cellWidth
            height: grid.cellHeight
            readonly property real near: Theme.soften(1 - Math.hypot(index % root.across - cols.value, Math.floor(index / root.across) - lines.value))
            z: near
            Tile {
                anchors.centerIn: parent
                width: 184
                scale: 1 + 0.08 * cell.near
                opacity: (root.hushed ? 0.62 + 0.38 * cell.near : 1) * (cell.x + cell.width > root.edge ? 1 - root.veil : 1)
                game: cell.modelData
                onUsed: { if (cell.index === grid.currentIndex) root.used(); else { grid.currentIndex = cell.index; Sound.play("move") } }
            }
        }
    }
}
