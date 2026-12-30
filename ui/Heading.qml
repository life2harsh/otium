import QtQuick

Item {
    property string title
    property string note
    property bool faint: false
    property real veil: 0
    Text {
        x: Theme.margin
        y: 118
        width: 1200
        elide: Text.ElideRight
        text: parent.title
        color: Theme.text
        opacity: parent.faint ? 0.5 : 1
        font { family: Theme.face; weight: Font.ExtraBold; variableAxes: Theme.weigh(Font.ExtraBold); pixelSize: 46; letterSpacing: -0.6 }
    }
    Text {
        x: Theme.margin
        y: 180
        text: parent.note
        opacity: 1 - parent.veil
        color: Theme.soft
        font { family: Theme.face; weight: Font.Medium; variableAxes: Theme.weigh(Font.Medium); pixelSize: 23 }
    }
}
