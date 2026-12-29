import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string bin: home + "/arcade/bin/"
    property var mode: ({ up: false, front: true, starting: "", output: "" })
    readonly property real day: 86400

    property var all: []
    property var order: []
    property int sel: 0
    readonly property string starting: mode.starting
    property bool loaded: false
    readonly property var pick: order[0] ?? null
    readonly property var shown: order.slice(0, 4)

    Theme { id: theme }
    function sorted() {
        const now = Date.now() / 1000, done = finished.ids
        const recent = g => g.last_played && now - g.last_played < 60 * day
        const rank = g => done.includes(g.id) ? 2 : recent(g) ? 0 : 1
        return all.filter(g => g.installed && g.status === "ready").sort((a, b) => rank(a) - rank(b)
            || (rank(a) === 0 ? b.last_played - a.last_played : (a.last_played ?? 0) - (b.last_played ?? 0)))
    }
    function load(text) {
        all = text.trim() ? JSON.parse(text) : []
        const next = sorted(), keep = order.map(g => next.find(n => n.id === g.id)).filter(g => g)
        order = keep.concat(next.filter(g => !keep.includes(g)))
        loaded = true
    }
    function tell(line) { service.write(line + "\n"); service.flush() }
    function act(what) {
        if (!mode.up || !mode.front) return
        if (what === "back") return tell("toggle")
        if (what === "steam" && starting) return tell("steam")
        if (!pick || starting) return
        if (what === "left") sel = Math.max(0, sel - 1)
        if (what === "right") sel = Math.min(shown.length - 1, sel + 1)
        if (what === "other") { order = order.slice(1).concat(order[0]); sel = 0 }
        if (what === "done") { finished.ids = finished.ids.concat(pick.id); finishedFile.writeAdapter(); order = order.slice(1).concat(order[0]); sel = 0 }
        if (what === "go") {
            const g = shown[sel]
            order = [g].concat(order.filter(x => x !== g))
            sel = 0
            tell("play " + g.id)
        }
    }

    Socket {
        id: service
        path: Quickshell.env("ARCADE_SOCK")
        connected: true
        onConnectedChanged: if (connected) root.tell("screen")
        parser: SplitParser {
            onRead: line => {
                const was = root.mode.up
                root.mode = JSON.parse(line)
                if (root.mode.up && !was) { root.sel = 0; list.running = true; sync.running = true }
            }
        }
    }
    FileView {
        id: finishedFile
        path: root.home + "/.config/arcade/finished.json"
        blockLoading: true
        printErrors: false
        JsonAdapter { id: finished; property list<string> ids: [] }
    }
    Process {
        id: list
        running: true
        command: ["sh", "-c", "cat ~/.local/share/arcade/games.d/*.json 2>/dev/null | jq -cs ."]
        stdout: StdioCollector { onStreamFinished: root.load(text) }
    }
    Process { id: sync; running: true; command: ["nice", root.bin + "arcade-sync"]; onExited: list.running = true }
    Process {
        running: root.mode.up && root.mode.front
        command: ["python3", "-I", Quickshell.shellDir + "/pad.py"]
        stdout: SplitParser { onRead: what => root.act(what) }
    }

    component Label: Text {
        color: theme.text
        font.family: theme.font
    }
    component Cover: Rectangle {
        property var game
        property bool on: false
        radius: theme.radius
        color: theme.card
        Label {
            anchors { fill: parent; margins: parent.width * 0.1 }
            visible: art.status !== Image.Ready
            text: game?.name ?? ""
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font { weight: Font.Bold; pixelSize: parent.width * 0.12 }
        }
        Image {
            id: art
            anchors.fill: parent
            source: game?.cover ? "file://" + game.cover : ""
            sourceSize.width: 600
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            layer.enabled: true
            layer.effect: MultiEffect { maskEnabled: true; maskSource: mask; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
        }
        Rectangle { id: mask; anchors.fill: art; radius: theme.radius; visible: false; layer.enabled: true }
        Rectangle { anchors.fill: parent; radius: theme.radius; color: "transparent"; border { width: on ? 3 : 0; color: theme.select } }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: cover
            required property var modelData
            readonly property bool main: modelData.name === root.mode.output
            screen: modelData
            visible: root.mode.up
            color: theme.back
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "arcade"
            WlrLayershell.layer: root.mode.front || !main ? WlrLayer.Overlay : WlrLayer.Bottom
            WlrLayershell.keyboardFocus: root.mode.front && main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Item {
            id: view
            visible: cover.main
            readonly property real u: height / 1080
            anchors.fill: parent
            focus: true
            Keys.onPressed: e => {
                const k = { [Qt.Key_Return]: "go", [Qt.Key_Enter]: "go", [Qt.Key_Space]: "go", [Qt.Key_Left]: "left", [Qt.Key_Right]: "right",
                            [Qt.Key_Tab]: "right", [Qt.Key_N]: "other", [Qt.Key_X]: "done", [Qt.Key_S]: "steam", [Qt.Key_Escape]: "back" }[e.key]
                if (k && !e.isAutoRepeat) { root.act(k); e.accepted = true }
            }

            Cover {
                id: big
                visible: root.pick !== null
                x: 200 * view.u
                anchors.verticalCenter: parent.verticalCenter
                width: 480 * view.u
                height: 720 * view.u
                game: root.pick
                on: root.sel === 0
                TapHandler { onTapped: { root.sel = 0; root.act("go") } }
            }
            Column {
                anchors { left: big.right; leftMargin: 90 * view.u; right: parent.right; rightMargin: 120 * view.u; top: big.top }
                visible: root.pick !== null
                spacing: 24 * view.u
                Label {
                    width: parent.width
                    text: root.pick?.name ?? ""
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    font { weight: Font.Bold; pixelSize: theme.titleSize * view.u }
                }
                Label {
                    visible: !!root.pick?.fps
                    text: Math.round(root.pick?.fps ?? 0) + " FPS"
                    color: theme.soft
                    font.pixelSize: theme.bodySize * view.u
                }
                Rectangle {
                    width: 200 * view.u
                    height: 64 * view.u
                    radius: theme.radius
                    color: root.sel === 0 ? theme.select : theme.card
                    Label {
                        anchors.centerIn: parent
                        text: root.starting ? "Starting…" : "Play"
                        color: root.sel === 0 ? theme.back : theme.text
                        font { weight: Font.DemiBold; pixelSize: theme.bodySize * view.u }
                    }
                    TapHandler { onTapped: { root.sel = 0; root.act("go") } }
                }
            }
            Row {
                anchors { left: big.right; leftMargin: 90 * view.u; bottom: big.bottom }
                spacing: theme.gap * view.u
                Repeater {
                    model: root.starting ? [] : root.shown.slice(1)
                    Cover {
                        required property int index
                        required property var modelData
                        width: 200 * view.u
                        height: 300 * view.u
                        game: modelData
                        on: root.sel === index + 1
                        TapHandler { onTapped: { root.sel = index + 1; root.act("go") } }
                    }
                }
            }
            Label {
                anchors.centerIn: parent
                visible: root.loaded && !root.pick
                text: "No games installed yet"
                color: theme.soft
                font.pixelSize: theme.bodySize * view.u
            }
            Label {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 48 * view.u }
                text: root.starting ? "S show Steam    Esc work" : "N another    X finished    Esc work"
                color: theme.soft
                font.pixelSize: theme.hintSize * view.u
            }
        }
    }
    }
}
