import QtQuick

Item {
    id: root
    property var game
    property bool centred: false
    readonly property var look: Games.look(game)
    readonly property bool drawn: art.status === Image.Ready
    readonly property real ratio: drawn ? art.implicitWidth / art.implicitHeight : 1
    readonly property real tall: Math.min(250, 150 + 100 / Math.max(1, ratio - 0.4))
    implicitWidth: drawn ? Math.min(620, tall * ratio) : name.width
    implicitHeight: drawn ? width / ratio : name.height
    Image {
        id: art
        anchors.fill: parent
        source: root.look.logo
        sourceSize.width: 900
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        mipmap: true
    }
    Text {
        id: name
        visible: !root.look.logo || art.status === Image.Error
        width: Math.min(implicitWidth, 860)
        text: root.game?.name ?? ""
        color: Theme.text
        wrapMode: Text.Wrap
        maximumLineCount: 3
        elide: Text.ElideRight
        lineHeight: 0.94
        horizontalAlignment: root.centred ? Text.AlignHCenter : Text.AlignLeft
        font { family: Theme.face; weight: Font.Black; variableAxes: Theme.weigh(Font.Black); pixelSize: text.length > 40 ? 58 : 82; letterSpacing: -1.5 }
    }
}
