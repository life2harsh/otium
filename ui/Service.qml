pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property bool up: Settings.preview
    property bool front: true
    property bool waiting: false
    property bool locked: false
    property string output: ""
    property string phase: "idle"
    property string game: ""
    property string reason: ""
    property string title: ""
    property string last: ""
    readonly property bool awake: up && front && !waiting && !locked
    readonly property bool busy: phase === "starting" || phase === "running"
    signal opened(bool unlocked)
    signal queued()

    function send(line) {
        if (socket.connected) { socket.write(line + "\n"); socket.flush() }
    }
    function play(id) { send("play " + id) }
    function hear(m) {
        const behind = waiting, was = up && !waiting, now = Object.assign({ state: "idle" }, m.game, { locked: undefined, queued: undefined }), stamp = JSON.stringify(now)
        if (m.output) output = m.output
        if (stamp !== last) {
            const stale = now.state === "failed" && last === ""
            if (now.id) { game = now.id; title = now.name }
            reason = now.reason ?? ""
            last = stamp
            phase = now.state === "exited" || stale ? "idle" : now.state
        }
        front = m.front
        waiting = !!m.waiting
        locked = !!m.game?.locked
        up = m.up
        if (up && !waiting && !was) opened(behind)
        if (waiting && !behind) queued()
    }
    Socket {
        id: socket
        path: Quickshell.env("ARCADE_SOCK") ?? ""
        connected: path !== ""
        onConnectedChanged: if (connected) root.send("screen")
        parser: SplitParser { onRead: line => root.hear(JSON.parse(line)) }
    }
    readonly property string note: {
        const shown = Games.find(busy ? game : "") ?? Games.row[0] ?? null, look = Games.look(shown)
        return JSON.stringify({ on: up, name: shown?.name ?? "", hero: look.hero, logo: look.logo, tint: look.tint })
    }
    onNoteChanged: if (!Settings.preview) lockNote.setText(note)
    FileView { id: lockNote; path: Quickshell.env("XDG_RUNTIME_DIR") + "/arcade-lock.json"; preload: false; printErrors: false }
}
