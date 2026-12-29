import QtQuick
import QtQuick.Shapes

Rectangle {
    id: root
    property string action
    property color ink: "white"
    readonly property string shape: Pad.kind === "sony" ? ({ go: "cross", back: "ring", library: "peak", search: "box" })[action] ?? "" : ""
    readonly property string letter: Pad.kind === "keys" ? ({ go: "Enter", back: "Esc", library: "L", options: "O", steam: "S", search: "/", next: "Tab" })[action]
        : ({ go: "A", back: "B", library: "Y", steam: "Y", search: "X", next: "RB" })[action] ?? ""
    implicitHeight: 34
    implicitWidth: Pad.kind === "keys" ? Math.max(34, label.width + 20) : 34
    radius: Pad.kind === "keys" ? 9 : 17
    color: "transparent"
    border { width: 2; color: Qt.alpha(ink, 0.75) }
    Text {
        id: label
        anchors.centerIn: parent
        visible: !root.shape && root.letter
        text: root.letter
        color: root.ink
        font { family: Theme.face; weight: Font.Bold; variableAxes: Theme.weigh(Font.Bold); pixelSize: 16 }
    }
    Column {
        anchors.centerIn: parent
        visible: root.action === "options" && Pad.kind !== "keys"
        spacing: 3
        Repeater { model: 3; Rectangle { width: 13; height: 2; color: root.ink } }
    }
    Shape {
        anchors.centerIn: parent
        width: 14
        height: 14
        visible: root.shape || (root.action === "steam" && Pad.kind === "sony")
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.ink
            strokeWidth: 2.4
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg {
                path: root.shape === "cross" ? "M1 1 L13 13 M13 1 L1 13"
                    : root.shape === "ring" ? "M7 0.5 A6.5 6.5 0 1 1 6.99 0.5" : root.shape === "box" ? "M1 1 H13 V13 H1 Z" : "M7 1 L13.5 12.5 L0.5 12.5 Z"
            }
        }
    }
}
