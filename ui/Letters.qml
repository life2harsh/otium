import QtQuick

Item {
    id: root
    property bool open: false
    property int at: 0
    readonly property var keys: [..."abcdefghijklmnopqrstuvwxyz0123456789", "Space", "Delete", "Done"]
    signal typed(string key)
    function move(what) {
        const next = at + ({ left: -1, right: 1, up: -13, down: 13 })[what]
        if (next < 0 || next >= keys.length || Math.abs(next - at) === 1 && Math.floor(next / 13) !== Math.floor(at / 13)) return false
        at = next
        return true
    }
    onOpenChanged: if (open) at = 0
    width: 13 * 74
    height: 3 * 74
    opacity: show.value
    visible: opacity > 0.01
    Glide { id: show; aim: root.open ? 1 : 0; pull: 220 }
    Glide { id: across; aim: root.at % 13; pull: 260; damp: 0.9 }
    Glide { id: down; aim: Math.floor(root.at / 13); pull: 260; damp: 0.9 }
    transform: Translate { y: 40 * (1 - show.value) }
    Rectangle { x: across.value * 74; y: down.value * 74; width: 74; height: 74; radius: 16; color: Theme.text }
    Repeater {
        model: root.keys
        Text {
            required property string modelData
            required property int index
            x: index % 13 * 74
            y: Math.floor(index / 13) * 74
            width: 74
            height: 74
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: modelData.length === 1 ? modelData.toUpperCase() : modelData
            color: root.at === index ? Theme.ink : Theme.text
            font { family: Theme.face; weight: Font.DemiBold; variableAxes: Theme.weigh(Font.DemiBold); pixelSize: modelData.length === 1 ? 28 : 18 }
            TapHandler { onTapped: { root.at = index; root.typed(modelData) } }
        }
    }
}
