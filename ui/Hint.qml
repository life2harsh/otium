import QtQuick

Row {
    id: root
    property string action
    property string label
    signal used()
    spacing: 12
    Glyph { action: root.action; anchors.verticalCenter: parent.verticalCenter }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        color: Theme.text
        font { family: Theme.face; weight: Font.Medium; variableAxes: Theme.weigh(Font.Medium); pixelSize: 21 }
    }
    TapHandler { onTapped: root.used() }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
}
