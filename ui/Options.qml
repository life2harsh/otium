import QtQuick

Rectangle {
    id: root
    property bool open: false
    property var game
    property var tint: [0.7, 0.5]
    property int index: 0
    signal leave()
    signal close()
    readonly property var rows: [
        { label: "Music", level: Settings.music, turn: d => Settings.music = d },
        { label: "Sounds", level: Settings.sounds, turn: d => Settings.sounds = d },
        { label: "Sound style", choice: Sound.styles[Settings.style], turn: d => Settings.style = (Settings.style + d + Sound.styles.length) % Sound.styles.length },
        { label: "Mute everything", on: Settings.muted, press: () => Settings.muted = !Settings.muted },
        { label: "Reduce motion", on: Settings.calm, press: () => Settings.calm = !Settings.calm },
        ...(game ? [{ label: "Finished this game", on: Settings.finished.includes(game.id), press: () => Settings.finish(game.id) }] : []),
        { label: "Back to work", press: () => root.leave() }
    ]
    function act(what) {
        const row = rows[index]
        if (what === "up" || what === "down") {
            const next = index + (what === "up" ? -1 : 1)
            if (next < 0 || next >= rows.length) return Sound.play("edge")
            index = next
            return Sound.play("move")
        }
        if (what === "left" || what === "right") {
            if (row.choice) { row.turn(what === "left" ? -1 : 1); Settings.save(); return Sound.play("select") }
            if (row.level === undefined) return Sound.play("edge")
            const next = Math.max(0, Math.min(1, Math.round(row.level * 10 + (what === "left" ? -1 : 1)) / 10))
            row.turn(next)
            Settings.save()
            return Sound.play(next === row.level ? "edge" : "move")
        }
        if (what === "go" && row.choice) return act("right")
        if (what === "go" && row.press) {
            row.press()
            Settings.save()
            Sound.play("select")
        }
    }
    onOpenChanged: if (open) index = 0
    width: 620
    height: parent.height
    property real slide: 0
    x: parent.width - width * slide
    visible: x < parent.width
    color: Theme.dusk(tint, 0.13)

    Column {
        anchors { fill: parent; margins: 56; topMargin: 84 }
        spacing: 6
        Text {
            text: "Options"
            color: Theme.text
            bottomPadding: 26
            font { family: Theme.face; weight: Font.ExtraBold; variableAxes: Theme.weigh(Font.ExtraBold); pixelSize: 46; letterSpacing: -0.6 }
        }
        Repeater {
            model: root.rows.length
            Rectangle {
                id: line
                required property int index
                readonly property var row: root.rows[index]
                readonly property bool on: root.index === index
                readonly property color ink: on ? Theme.ink : Theme.text
                width: parent.width
                height: 76
                radius: 16
                color: on ? Theme.text : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.quick * 0.6 } }
                Text {
                    anchors { verticalCenter: parent.verticalCenter; left: parent.left; leftMargin: 24 }
                    text: line.row.label
                    color: line.ink
                    font { family: Theme.face; weight: Font.DemiBold; variableAxes: Theme.weigh(Font.DemiBold); pixelSize: 25 }
                }
                TapHandler { onTapped: { root.index = line.index; root.act("go") } }
                Row {
                    anchors { verticalCenter: parent.verticalCenter; right: parent.right; rightMargin: 24 }
                    visible: line.row.level !== undefined
                    spacing: 5
                    Repeater {
                        model: 10
                        Rectangle {
                            id: step
                            required property int index
                            width: 13
                            height: 28
                            radius: 4
                            color: Qt.alpha(line.ink, index < Math.round((line.row.level ?? 0) * 10) ? 1 : 0.22)
                            TapHandler { onTapped: { line.row.turn((step.index + 1) / 10); root.index = line.index; Settings.save(); Sound.play("move") } }
                        }
                    }
                }
                Text {
                    anchors { verticalCenter: parent.verticalCenter; right: parent.right; rightMargin: 24 }
                    text: line.row.choice ?? ""
                    color: line.ink
                    font { family: Theme.face; weight: Font.Medium; variableAxes: Theme.weigh(Font.Medium); pixelSize: 25 }
                }
                Rectangle {
                    anchors { verticalCenter: parent.verticalCenter; right: parent.right; rightMargin: 24 }
                    visible: line.row.on !== undefined
                    width: 62
                    height: 34
                    radius: 17
                    color: Qt.alpha(line.ink, line.row.on ? 1 : 0.25)
                    Rectangle {
                        width: 26
                        height: 26
                        radius: 13
                        y: 4
                        x: line.row.on ? 32 : 4
                        color: line.on ? "white" : line.row.on ? Theme.ink : "white"
                        Behavior on x { NumberAnimation { duration: Theme.quick * 0.7 } }
                    }
                }
            }
        }
    }
    Row {
        anchors { left: parent.left; leftMargin: 80; bottom: parent.bottom; bottomMargin: 40 }
        spacing: 34
        Hint { action: "back"; label: "Close"; onUsed: root.close() }
    }
}
