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
        property bool early: false
        onGameChanged: { early = false; Qt.callLater(() => early = drawn) }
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
            width: plate.game?.wall ? parent.width : height * 1920 / 620
            x: plate.game?.wall ? 0 : parent.width * 0.56 - width / 2
            source: plate.look.hero
            sourceSize.height: 1000
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity { enabled: plate.early; NumberAnimation { duration: Theme.smooth } }
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
        Loader {
            anchors.fill: parent
            z: -1
            active: !!plate.game && (plate.drawn || plate.early && art.opacity < 1)
            sourceComponent: Scene { look: plate.look; layer { enabled: true; samples: 4; smooth: true } }
        }
    }
    onGuestChanged: swap()
    function swap() {
        const on = mix.aim ? over : under, off = mix.aim ? under : over
        if (mix.running && mix.value !== mix.aim) return
        if (!guest) { if (cover.value === 0) on.game = off.game = null; return }
        if (on.game?.id === guest.id) { off.game = null; return }
        if (cover.value === 0) { on.game = guest; return }
        if (off.game?.id !== guest.id) off.game = guest
        if (off.ready) mix.aim = 1 - mix.aim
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
        Item {
            z: 9
            anchors.fill: parent
            opacity: cover.value
            visible: opacity > 0.002
            Plate { id: under; show: mix.value < 1 ? 1 : 0 }
            Plate { id: over; show: mix.value }
        }
        Glide { id: cover; pull: 70; aim: root.guest && (mix.aim ? over : under).ready ? 1 : 0; onValueChanged: Qt.callLater(root.swap) }
        Glide { id: mix; pull: 60; onValueChanged: Qt.callLater(root.swap) }
        Connections { target: under; function onReadyChanged() { root.swap() } }
        Connections { target: over; function onReadyChanged() { root.swap() } }
    }
}
