import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property var look
    readonly property real hue: look.tint[0]
    readonly property bool wide: width > height
    function shade(turn, sat, val) { return Qt.hsva((hue + turn + 1) % 1, sat, val, 1) }
    function ridge(level, rough, salt) {
        const steps = wide ? 8 : 4, at = i => Math.sin((look.seed + salt) * 0.7 + i * 1.9) * 0.6 + Math.sin(salt * 3 + i * 0.83 + look.seed) * 0.4
        let path = "M0 " + height, y = i => height * (level - rough * at(i))
        path += " L0 " + y(0)
        for (let i = 1; i <= steps; i++) {
            const x0 = width * (i - 1) / steps, x1 = width * i / steps, mid = (x0 + x1) / 2
            path += " C" + mid + " " + y(i - 1) + " " + mid + " " + y(i) + " " + x1 + " " + y(i)
        }
        return path + " L" + width + " " + height + " Z"
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: root.shade(0.08, 0.75, 0.2) }
            GradientStop { position: 0.42; color: root.shade(0.02, 0.68, 0.55) }
            GradientStop { position: 0.72; color: root.shade(-0.09, 0.55, 0.95) }
        }
    }
    Rectangle {
        width: root.height * (root.wide ? 0.42 : 0.34)
        height: width
        radius: width / 2
        x: root.width * (root.wide ? 0.58 : 0.5) - (root.wide ? 0 : width / 2)
        y: root.height * 0.3
        gradient: Gradient {
            GradientStop { position: 0; color: root.shade(-0.14, 0.25, 1) }
            GradientStop { position: 1; color: root.shade(-0.05, 0.6, 0.98) }
        }
    }
    Repeater {
        model: [[0.64, 0.06, 1, 0.6, 0.55], [0.74, 0.07, 5, 0.7, 0.33], [0.86, 0.06, 9, 0.75, 0.16]]
        Shape {
            required property var modelData
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1
                fillColor: root.shade(0.03, modelData[3], modelData[4])
                PathSvg { path: root.width > 0 ? root.ridge(modelData[0], modelData[1], modelData[2]) : "" }
            }
        }
    }
}
