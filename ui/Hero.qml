import QtQuick
import Quickshell

Item {
    id: root
    property real at: 0
    property var guest: null
    property bool moving: true
    property real push: 0

    component Plate: Item {
        id: plate
        property var game
        property real show: 0
        property bool warm: false
        readonly property var look: Games.look(game)
        readonly property bool drawn: !look.hero || art.status === Image.Error
        readonly property bool ready: drawn || art.status === Image.Ready
        onReadyChanged: if (ready) { warm = true; cool.start() }
        Timer { id: cool; interval: 150; onTriggered: plate.warm = false }
        width: parent.width
        height: parent.height
        opacity: Math.max(show, warm ? 0.004 : 0)
        visible: opacity > 0
        Image {
            id: art
            height: parent.height
            width: height * 1920 / 620
            x: parent.width * 0.56 - width / 2
            source: plate.look.hero
            sourceSize.height: 960
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
        Loader {
            anchors.fill: parent
            active: !!plate.game && plate.drawn
            sourceComponent: Scene { look: plate.look; layer { enabled: true; samples: 4; smooth: true } }
        }
    }
    function restart() { drift.value = 0 }

    Item {
        id: camera
        width: parent.width
        height: 870
        scale: 1.03 + 0.035 * drift.value + 0.09 * root.push
        x: -22 + 44 * drift.value
        FrameAnimation {
            id: drift
            property real clock: 0
            property real value: 0
            running: root.moving && !Settings.calm
            onValueChanged: if (value === 0) clock = 0
            onTriggered: { clock += frameTime; value = 0.5 - 0.5 * Math.cos(clock * Math.PI / 32) }
        }
        Repeater {
            model: ScriptModel { values: Games.row; objectProp: "id" }
            Plate {
                required property var modelData
                required property int index
                readonly property real away: index - root.at
                game: modelData
                x: 110 * Math.max(-1, Math.min(1, away))
                z: index
                show: away >= 1 || away <= -1 ? 0 : away <= 0 ? 1 : Theme.soften(1 - away)
            }
        }
        Plate {
            id: other
            z: 9
            show: cover.value
            Glide {
                id: cover
                pull: 70
                aim: root.guest && other.game?.id === root.guest.id && other.ready ? 1 : 0
                onValueChanged: other.swap()
            }
            function swap() { if (root.guest && game?.id !== root.guest.id && cover.value < 0.02) game = root.guest }
            Connections { target: root; function onGuestChanged() { other.swap() } }
        }
    }
}
