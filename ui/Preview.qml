import QtQuick
import Quickshell
import Quickshell.Io

FloatingWindow {
    id: root
    implicitWidth: 1920
    implicitHeight: 1080
    color: "black"
    property int frames: 0
    property var gaps: []
    property bool timed: false
    Stage { id: stage }
    Connections { target: stage.Window.window; function onFrameSwapped() { root.frames++ } }
    FrameAnimation { running: root.timed; onTriggered: root.gaps.push(frameTime * 1000) }
    Timer {
        id: driver
        property var steps: []
        repeat: true
        triggeredOnStart: true
        onTriggered: { stage.view.act(steps.shift()); if (!steps.length) stop() }
    }
    IpcHandler {
        target: "ui"
        function act(what: string): void { stage.view.act(what) }
        function hear(json: string): void { Service.hear(JSON.parse(json)) }
        function type(text: string): void { for (const c of text) stage.view.type(c) }
        function pad(kind: string): void { Pad.kind = kind }
        function shot(path: string): void { stage.grabToImage(r => r.saveToFile(path)) }
        function drive(steps: string, gap: int): void { driver.steps = steps.split(","); driver.interval = gap; driver.restart() }
        function times(): string {
            const all = root.gaps.slice().sort((a, b) => a - b), at = p => Math.round(all[Math.min(all.length - 1, Math.floor(all.length * p))])
            const text = all.length + " frames, median " + at(0.5) + ", 99% " + at(0.99) + ", worst " + at(1) + " ms, over 20 ms: " + all.filter(t => t > 20).length + ", over 33 ms: " + all.filter(t => t > 33.4).length
            root.gaps = []
            root.timed = true
            return text
        }
        function count(): int { return root.frames }
        function where(): string { return JSON.stringify({ view: stage.view.view, sel: stage.view.sel, place: stage.view.place, game: stage.view.chosen?.id, phase: Service.phase, sheet: stage.view.sheet, style: Settings.style, fade: Sound.fade, row: Games.row.map(g => g.id) }) }
    }
}
