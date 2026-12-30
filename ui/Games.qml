pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property var all: []
    property var art: ({})
    property bool loaded: false
    readonly property var row: [...all.slice(0, 1), ...Store.coming, ...all.slice(1)].slice(0, 4)

    function find(id) { return all.find(g => g.id === id) ?? null }
    function sort(list) {
        const now = Date.now() / 1000, done = Settings.finished
        const at = g => g.last_played ?? g.added ?? 0, recent = g => now - at(g) < 60 * 86400
        const rank = g => done.includes(g.id) ? 2 : recent(g) ? 0 : 1
        const out = list.filter(g => g.installed && g.status === "ready").sort((a, b) => rank(a) - rank(b)
            || (rank(a) === 0 ? at(b) - at(a) : (a.last_played ?? 0) - (b.last_played ?? 0)))
        const last = out.findIndex(g => g.last_played)
        return last > 0 && rank(out[last]) === 0 ? [out[last], ...out.filter((g, i) => i !== last)] : out
    }
    function file(path) { return path ? "file://" + encodeURI(path).replace(/#/g, "%23").replace(/\?/g, "%3F") : "" }
    function look(game) {
        const a = game ? art[game.id] ?? {} : {}
        let seed = 7
        for (const c of game?.name ?? "") seed = (seed * 31 + c.charCodeAt(0)) % 9973
        return { hero: file(game?.wall ?? a.hero), logo: file(a.logo), cover: file(a.cover ?? game?.cover),
                 tint: a.tint ?? [(seed % 360) / 360, 0.6], seed: seed }
    }
    function when(game) {
        if (!game?.last_played) return "Not played yet"
        const days = Math.round((new Date().setHours(0, 0, 0, 0) - new Date(game.last_played * 1000).setHours(0, 0, 0, 0)) / 86400000)
        return days < 1 ? "Played today" : days < 2 ? "Played yesterday" : days < 14 ? "Played " + days + " days ago"
            : days < 60 ? "Played " + Math.round(days / 7) + " weeks ago" : "Last played in " + new Date(game.last_played * 1000).toLocaleString(Qt.locale("en"), "MMMM yyyy")
    }
    function refresh() { list.running = true }
    function sync() { finder.running = Settings.live }
    function resort() { all = sort(all) }

    Process {
        id: list
        running: true
        command: ["sh", "-c", 'cat "$1"/games.d/*.json 2>/dev/null | jq -cs .; echo; cat "$1"/art/index.json 2>/dev/null | jq -c .', "sh", Settings.data]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n").filter(x => x)
                root.art = lines[1] ? JSON.parse(lines[1]) : {}
                const next = lines[0] ? root.sort(JSON.parse(lines[0])) : []
                if (JSON.stringify(next) !== JSON.stringify(root.all)) root.all = next
                root.loaded = true
            }
        }
    }
    Process {
        id: finder
        running: Settings.live
        command: ["sh", "-c", 'nice "$1"/arcade-sync; nice python3 -I "$2"/art.py; nice "$1"/arcade-owned >/dev/null', "sh", Settings.bin, Quickshell.shellDir]
        onExited: { root.refresh(); Store.refresh() }
    }
    Connections {
        target: Service
        function onOpened() { root.refresh(); root.sync() }
        function onPhaseChanged() { if (!Service.busy) root.refresh() }
    }
}
