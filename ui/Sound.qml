pragma Singleton
import QtQuick
import QtMultimedia
import Quickshell

Singleton {
    id: root
    readonly property var styles: ["Felt", "Wood", "Cushion"]
    readonly property var takes: ["move1", "move2", "move3", "move4", "edge1", "select1", "select2", "back1", "back2", "launch1", "open1"]
    readonly property bool playing: Service.awake && !Service.busy && !Settings.muted && Settings.music > 0
    property real fade: playing ? 1 : 0
    property var last: ({})
    Behavior on fade { NumberAnimation { duration: root.playing ? 2600 : 900; easing.type: Easing.InOutSine } }
    onPlayingChanged: if (playing) music.play()
    onFadeChanged: if (fade === 0) music.pause()

    function play(name) {
        if (Settings.muted || Settings.sounds === 0) return
        const now = Date.now(), before = last[name] ?? { take: -1, at: 0 }
        const fit = takes.map((t, i) => i).filter(i => takes[i].startsWith(name)), fresh = fit.filter(i => i !== before.take)
        const take = (fresh.length ? fresh : fit)[Math.floor(Math.random() * (fresh.length || fit.length))]
        const effect = effects.objectAt(take)
        effect.volume = Settings.sounds * (0.82 + 0.18 * Math.random()) * (now - before.at < 200 ? 0.4 : 1)
        effect.play()
        last[name] = { take: take, at: now }
    }
    MediaPlayer {
        id: music
        source: Qt.resolvedUrl("sound/evening.ogg")
        loops: MediaPlayer.Infinite
        audioOutput: AudioOutput { volume: Settings.music * root.fade }
        Component.onCompleted: if (root.playing) play()
    }
    Instantiator {
        id: effects
        model: root.takes
        SoundEffect {
            required property string modelData
            source: "sound/" + (root.styles[Settings.style] ?? root.styles[0]).toLowerCase() + "/" + modelData + ".wav"
        }
    }
}
