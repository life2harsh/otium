import QtQuick
import Quickshell

Item {
    id: root
    property real at: 0
    property bool more: false
    property color glow
    readonly property int last: Games.row.length - (more ? 0 : 1)
    readonly property real small: 138
    readonly property real big: 206
    signal picked(int index)
    function start(i) { return i * (small + 24) + (big - small) * Theme.soften(i - at) }
    function size(i) { return small + (big - small) * Theme.soften(1 - Math.abs(i - at)) }
    height: big * 1.5
    x: Theme.margin - 20 * Math.max(0, at)

    Rectangle {
        readonly property real on: Math.max(0, Math.min(root.last, root.at))
        readonly property int a: Math.min(Math.floor(on), Math.max(0, root.last - 1))
        readonly property real part: Theme.soften(on - a)
        readonly property real wide: root.size(a) + (root.size(a + 1) - root.size(a)) * part
        x: root.start(a) + (root.start(a + 1) - root.start(a)) * part + (root.at - on) * 130 - 7
        width: wide + 14
        height: wide * 1.5 + 14
        y: root.height + 7 - height
        z: 1
        visible: root.last >= 0
        radius: 21
        color: "transparent"
        border { width: 3; color: Theme.text }
    }
    component Seat: Tile {
        property int spot
        x: root.start(spot)
        y: root.height - height
        scale: root.size(spot) / width
        transformOrigin: Item.BottomLeft
        onUsed: root.picked(spot)
    }
    Repeater {
        model: ScriptModel { values: Games.row; objectProp: "id" }
        Seat {
            required property var modelData
            required property int index
            game: modelData
            spot: index
        }
    }
    Seat {
        id: rest
        visible: root.more
        spot: Games.row.length
        Grid {
            anchors.fill: parent
            columns: 2
            Repeater {
                model: Games.all.filter(g => !Games.row.includes(g)).concat(Store.best).slice(0, 4)
                Image {
                    required property var modelData
                    width: rest.width / 2
                    height: rest.height / 2
                    source: Games.look(modelData).cover
                    sourceSize.width: 210
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
        }
        Rectangle { anchors.fill: parent; color: Qt.alpha(root.glow, 0.58) }
        Text {
            anchors.centerIn: parent
            text: "Library"
            color: Theme.text
            font { family: Theme.face; weight: Font.Bold; variableAxes: Theme.weigh(Font.Bold); pixelSize: 34 }
        }
    }
}
