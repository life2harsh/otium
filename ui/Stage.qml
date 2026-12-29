import QtQuick

FocusScope {
    id: root
    anchors.fill: parent
    focus: true
    readonly property alias view: main
    Console {
        id: main
        height: 1080
        width: root.height > 0 ? 1080 * root.width / root.height : 1920
        scale: root.height / 1080
        transformOrigin: Item.TopLeft
    }
}
