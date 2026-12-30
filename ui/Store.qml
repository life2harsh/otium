pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property var owned: []
    property var picks: []
    property var deals: ({})
    property var jobs: ({})
    property var checks: ({})
    property var asked: ({})
    property var queue: []
    property string news: ""
    property string trouble: ""
    property var wish: null
    property var parting: null
    property var weight: null
    property bool looking: false
    property bool broken: false
    readonly property var active: Object.keys(jobs).filter(a => jobs[a].state !== "failed")
    readonly property var family: owned.filter(g => g.owner === "family").map(g => g.id)
    readonly property string arriving: active.filter(a => jobs[a].state !== "waiting").join()
    readonly property var coming: arriving.split(",").map(a => owned.find(g => g.appid == a)).filter(g => g && !Games.find(g.id)).map(g => Object.assign({}, g, { coming: true }))
    readonly property var idle: owned.filter(g => !g.installed && !Games.find(g.id)).sort((a, b) => a.name.localeCompare(b.name))
    readonly property var best: picks.map(p => (Object.assign({}, idle.find(g => g.appid === p.appid), p))).filter(p => p.minutes !== undefined)
    readonly property int today: Math.floor(clock.date.getTime() / 60000) * 60
    readonly property bool stale: today - (deals.updated ?? 0) > 20 * 3600
    readonly property var offers: {
        const live = g => !g.ends || g.ends > today, rows = [], size = n => n === 2 ? "two" : "three"
        const add = (head, side, games) => { if (games.length) rows.push({ head: head, side: side }, ...games) }
        add("One at a time", "", (deals.singles ?? []).filter(live))
        for (const set of (deals.bundles ?? []).filter(b => b.games.every(live))) add("A set of " + size(set.games.length), money(set.total) + " in all", set.games)
        add("Waiting", "", (deals.waiting ?? []).filter(live))
        return rows
    }
    SystemClock { id: clock; enabled: Service.awake; precision: SystemClock.Minutes }

    function money(n) {
        const code = deals.currency || "INR", cents = Math.round(n * 100)
        return ({ INR: "₹", USD: "$", EUR: "€", GBP: "£", JPY: "¥", KRW: "₩", BRL: "R$", CAD: "CA$", AUD: "A$" }[code] ?? code + " ")
            + (cents / 100).toLocaleString(Qt.locale(code === "INR" ? "en_IN" : "en_US"), "f", cents % 100 ? 2 : 0)
    }
    function like(g) { return g.like ? "Like " + g.like : g.reason?.replace(/:\s*([^:]*,[^:]*)?$/, "") }
    function plain(text) { return text?.replace(/[™®©]/g, "").trim() }
    function tidy(games) {
        return (games ?? []).map(g => Object.assign({}, g, { id: "steam-" + g.appid, name: plain(g.name), reason: plain(like(g)) }))
    }
    function ends(at) {
        if (!at) return ""
        const days = Math.round((new Date(at * 1000).setHours(0, 0, 0, 0) - new Date(today * 1000).setHours(0, 0, 0, 0)) / 86400000)
        return days < 1 ? "Ends today" : days < 2 ? "Ends tomorrow" : "Ends " + new Date(at * 1000).toLocaleDateString(Qt.locale("en"), "d MMMM")
    }
    function runs(g) {
        return g?.verdict ?? ({ measured: "Runs well", likely: "Runs well", uncertain: "Might run", heavy: "Too heavy", unsupported: "Might not work" })[g?.runs] ?? ""
    }
    function cap(text) { return text ? text[0].toUpperCase() + text.slice(1) : "" }
    function progress(appid) {
        const job = jobs[appid]
        return !job ? "" : job.state === "downloading" ? "Downloading, " + job.percent + "%" : job.state === "installed" ? "Almost ready" : job.state === "failed" ? cap(job.reason) : "Confirm in Steam"
    }
    function want(games) {
        const now = Date.now(), fresh = games.filter(g => g?.appid && !Games.art[g.id]?.cover && now - (asked[g.id] ?? 0) > 600000)
        for (const g of fresh) asked[g.id] = now
        queue = fresh.map(g => g.appid).concat(queue)
        next()
    }
    function scene(game) {
        wish = game
        if (!game?.appid || painter.running || Games.art[game.id]?.hero || Date.now() - (asked["scene" + game.id] ?? 0) < 600000) return
        asked["scene" + game.id] = Date.now()
        painter.command = ["nice", "python3", "-I", Quickshell.shellDir + "/art.py", "--scene", game.appid, game.name]
        painter.running = true
    }
    function next() {
        if (art.running || !queue.length) return
        art.command = ["nice", "python3", "-I", Quickshell.shellDir + "/art.py", "--covers", ...queue.slice(0, 3)]
        queue = queue.slice(3)
        art.running = true
    }
    function check(appid) {
        checker.running = false
        checker.app = appid
        checker.running = true
    }
    function set(appid, job) {
        const all = Object.assign({}, jobs)
        if (job) all[appid] = job; else delete all[appid]
        jobs = all
    }
    function weigh(id) {
        weight = null
        scale.running = false
        if (!id) return
        scale.id = id
        scale.running = true
    }
    function remove(game) {
        if (remover.running) return
        parting = { id: game.id, name: game.name, state: "waiting" }
        remover.running = true
    }
    function install(appid) { if (!active.includes(String(appid))) set(appid, { state: "waiting", percent: 0 }) }
    function watch(appid) { if (!jobs[appid]) set(appid, { state: "waiting", percent: 0, seen: true }) }
    function refresh() { load.running = true; if (Settings.live) ongoing.running = true }
    function look() {
        for (const a in jobs) if (jobs[a].state === "failed") set(a, null)
        if (stale && Settings.live) finder.running = true
    }

    onComingChanged: { want(coming); if (coming.length) scene(coming[0]) }
    onOffersChanged: if (looking) want(offers)
    function settle(all) { for (const a in jobs) if (jobs[a].state === "installed" && (all || Games.find("steam-" + a))) set(a, null) }
    Connections { target: Games; function onAllChanged() { root.settle(false) } }
    Connections { target: Service; function onOpened() { root.settle(true) } function onAwakeChanged() { if (Service.awake && Settings.live) ongoing.running = true } }
    Process {
        id: load
        running: true
        command: ["sh", "-c", 'for f in owned picks deals; do jq -c . "$1/$f.json" 2>/dev/null || echo "{}"; done', "sh", Settings.data]
        stdout: StdioCollector {
            onStreamFinished: {
                const [owned, picks, deals] = text.split("\n").slice(0, 3).map(l => JSON.parse(l || "{}"))
                root.owned = root.tidy(owned.games).map(g => Object.assign(g, { minutes: g.playtime_minutes }))
                root.trouble = owned.reason ?? ""
                root.picks = root.tidy(picks.games)
                root.deals = Object.assign({}, deals, { singles: root.tidy(deals.singles), waiting: root.tidy(deals.waiting), bundles: (deals.bundles ?? []).map(b => Object.assign({}, b, { games: root.tidy(b.games) })) })
            }
        }
    }
    Process { id: art; onExited: { Games.refresh(); root.next() } }
    Process { id: painter; onExited: { Games.refresh(); root.scene(root.wish) } }
    Process { id: finder; command: ["sh", "-c", 'nice "$1/arcade-owned" && nice "$1/arcade-deals"', "sh", Settings.bin]; onExited: code => { root.broken = code !== 0; load.running = true } }
    readonly property bool failed: broken || !!trouble
    readonly property alias finding: finder.running
    readonly property alias checking: checker.running
    Process {
        id: checker
        property int app
        command: ["timeout", "20", Settings.bin + "/arcade-install", "--check", app]
        stdout: SplitParser { onRead: line => root.checks = Object.assign({}, root.checks, { [checker.app]: JSON.parse(line) }) }
    }
    Process {
        id: scale
        property string id
        command: [Settings.bin + "/arcade-remove", "--check", id]
        stdout: SplitParser { onRead: line => { const said = JSON.parse(line); if (said.state === "ok") root.weight = Object.assign(said, { id: scale.id }) } }
    }
    Process {
        id: remover
        command: [Settings.bin + "/arcade-remove", root.parting?.id ?? ""]
        stdout: SplitParser {
            onRead: line => {
                const now = JSON.parse(line)
                if (now.state !== "gone") return root.parting = Object.assign({}, root.parting, now)
                root.news = root.parting.name + " is uninstalled"
                fade.restart()
                root.parting = null
                Games.refresh()
                Games.sync()
            }
        }
        onExited: if (root.parting && root.parting.state !== "failed") root.parting = null
    }
    Timer { id: dropped; interval: 30000; onTriggered: remover.running = false }
    Connections { target: Service; function onFrontChanged() { if (Service.front && remover.running) dropped.restart(); else dropped.stop() } }
    Process {
        id: ongoing
        command: [Settings.bin + "/arcade-install", "--active"]
        stdout: SplitParser { onRead: line => JSON.parse(line).forEach(a => root.watch(a)) }
    }
    Instantiator {
        model: ScriptModel { values: Service.up ? root.active : [] }
        Process {
            id: job
            required property var modelData
            property bool seen
            Component.onCompleted: { seen = !!root.jobs[modelData].seen; command = [Settings.bin + "/arcade-install", ...(seen ? ["--watch"] : []), modelData]; running = true }
            stdout: SplitParser {
                onRead: line => {
                    const now = JSON.parse(line)
                    if (now.state === "installed") {
                        root.news = (root.owned.find(g => g.appid == job.modelData)?.name ?? "Your game") + " is ready to play"
                        fade.restart()
                        root.set(job.modelData, { state: "installed", percent: 100, seen: true })
                        Games.sync()
                    } else if (now.state === "failed" && job.seen && root.jobs[job.modelData]?.state === "waiting") root.set(job.modelData, null)
                    else root.set(job.modelData, { state: now.state, percent: now.percent ?? 0, reason: now.reason ?? "", seen: true })
                }
            }
        }
    }
    Timer { id: fade; interval: 60000; onTriggered: root.news = "" }
}
