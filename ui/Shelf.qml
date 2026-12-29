import QtQuick

FocusScope {
    id: root
    property real depth: 0
    property bool warm: false
    property bool open: false
    property alias index: grid.currentIndex
    readonly property var game: Games.all[grid.currentIndex] ?? null
    readonly property int across: Math.floor(grid.width / grid.cellWidth)
    signal used()
    function move(what) {
        const step = ({ left: -1, right: 1, up: -across, down: across })[what], last = Games.all.length - 1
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
    opacity: Math.max(Theme.soften(depth * 1.4 - 0.4), warm ? 0.004 : 0)
    visible: opacity > 0
    transform: Translate { y: 90 * (1 - root.depth) }

    Text {
        x: Theme.margin
        y: 84
        width: 1200
        elide: Text.ElideRight
        text: root.game?.name ?? ""
        color: Theme.text
        font { family: Theme.face; weight: Font.ExtraBold; variableAxes: Theme.weigh(Font.ExtraBold); pixelSize: 46; letterSpacing: -0.6 }
    }
    Text {
        x: Theme.margin
        y: 146
        text: Games.when(root.game)
        color: Theme.soft
        font { family: Theme.face; weight: Font.Medium; variableAxes: Theme.weigh(Font.Medium); pixelSize: 23 }
    }
    GridView {
        id: grid
        anchors { fill: parent; leftMargin: Theme.margin - 16; rightMargin: Theme.margin - 16; topMargin: 206; bottomMargin: 104 }
        cellWidth: 217
        cellHeight: 318
        topMargin: 24
        bottomMargin: 24
        model: Games.all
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
                game: cell.modelData
                onUsed: { if (cell.index === grid.currentIndex) root.used(); else { grid.currentIndex = cell.index; Sound.play("move") } }
            }
        }
    }
}
