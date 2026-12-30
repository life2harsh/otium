pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property var all: []
    property var pictures: []
    property string said: ""

    function look() { list.running = true }
    function browse() { find.running = true }
    function run(verb, path) {
        if (work.running) return
        work.command = [Settings.bin + "/arcade-shots", verb, path]
        work.running = true
    }
    function done(verb, path, code) {
        said = ({ copy: ["Copied", "Couldn't copy"], show: ["", "Couldn't open the folder"], trash: ["Moved to trash", "Couldn't delete"] })[verb][code ? 1 : 0]
        fade.restart()
        if (verb === "trash") look()
        if (code) return
        if (verb === "show") Service.send("toggle")
        if (verb === "trash" && Settings.wallpaper === path) Settings.paper("", false)
    }
    Timer { id: fade; interval: 3000; onTriggered: root.said = "" }
    Process { id: work; onExited: code => root.done(command[1], command[2], code) }
    Process {
        id: list
        command: [Settings.bin + "/arcade-shots", "list"]
        stdout: StdioCollector { onStreamFinished: root.all = JSON.parse(text || "[]").map(s => Object.assign(s, { id: "steam-" + s.app, name: Store.plain(s.name), appid: s.app.length < 11 ? Number(s.app) : undefined, group: Store.plain(s.name) })) }
    }
    Process {
        id: find
        command: ["sh", "-c", 'find -L "$(xdg-user-dir PICTURES)" -maxdepth 2 -name Screenshots -prune -o -type f -size -40M \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \\) -printf "%T@\\t%p\\n" | sort -rn | head -100 | cut -f2-']
        stdout: StdioCollector {
            onStreamFinished: root.pictures = text.split("\n").filter(p => p).map(p => ({ id: "wall:" + p, wall: p, thumb: p, name: p.replace(/^.*\/|\.\w+$/g, ""), group: "Your pictures" }))
        }
    }
}
