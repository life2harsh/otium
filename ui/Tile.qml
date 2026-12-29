import QtQuick
import Quickshell.Widgets

Item {
    id: root
    property var game
    default property alias inside: frame.data
    readonly property var look: Games.look(game)
    signal used()
    width: 206
    height: width * 1.5
    ClippingRectangle {
        id: frame
        anchors.fill: parent
        radius: width * 0.075
        color: "#33000000"
        Loader {
            anchors.fill: parent
            active: !!root.game && art.status !== Image.Ready && art.status !== Image.Loading
            sourceComponent: Item {
                Scene { anchors.fill: parent; look: root.look }
                Text {
                    anchors { fill: parent; margins: parent.width * 0.09 }
                    text: root.game?.name ?? ""
                    color: Theme.text
                    wrapMode: Text.Wrap
                    elide: Text.ElideRight
                    maximumLineCount: 4
                    lineHeight: 0.95
                    font { family: Theme.face; weight: Font.ExtraBold; variableAxes: Theme.weigh(Font.ExtraBold); pixelSize: parent.width * Math.min(0.13, 1.25 / Math.max(...text.split(" ").map(w => w.length), 1)) }
                }
            }
        }
        Image {
            id: art
            anchors.fill: parent
            source: root.game ? root.look.cover : ""
            sourceSize.width: 420
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            mipmap: true
        }
    }
    TapHandler { onTapped: root.used() }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
}
