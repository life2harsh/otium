pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    readonly property string home: Quickshell.env("HOME")
    readonly property string data: Quickshell.env("OTIUM_DATA") ?? home + "/.local/share/otium"
    readonly property string conf: Quickshell.env("OTIUM_CONF") ?? home + "/.config/otium"
    readonly property string bin: Quickshell.env("OTIUM_BIN") ?? Quickshell.shellDir + "/../bin"
    readonly property bool preview: !!Quickshell.env("OTIUM_PREVIEW")
    readonly property bool live: !preview || !!Quickshell.env("OTIUM_LIVE")
    property alias music: saved.music
    property alias sounds: saved.sounds
    property alias muted: saved.muted
    property alias style: saved.style
    property alias calm: saved.calm
    property alias finished: done.ids
    property alias wallpaper: saved.wallpaper
    property alias still: saved.still

    function paper(path, on) { wallpaper = path; still = on; save() }
    function save() { file.writeAdapter() }
    function finish(id) {
        done.ids = done.ids.includes(id) ? done.ids.filter(x => x !== id) : done.ids.concat(id)
        doneFile.writeAdapter()
    }
    FileView {
        id: file
        path: conf + "/ui.json"
        blockLoading: true
        printErrors: false
        JsonAdapter {
            id: saved
            property real music: 0.3
            property real sounds: 0.4
            property bool muted: false
            property int style: 0
            property bool calm: false
            property string wallpaper: ""
            property bool still: false
        }
    }
    FileView {
        id: doneFile
        path: conf + "/finished.json"
        blockLoading: true
        printErrors: false
        JsonAdapter { id: done; property list<string> ids: [] }
    }
}
