pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property string face: font.name
    readonly property color text: "#FFFFFF"
    readonly property color soft: "#C9CBD6"
    readonly property color ink: "#10101A"
    readonly property color warn: "#FFC27A"
    readonly property int margin: 104
    readonly property int panel: 620
    readonly property int quick: Settings.calm ? 0 : 220
    readonly property int smooth: Settings.calm ? 0 : 520
    readonly property int slow: Settings.calm ? 200 : 900
    function weigh(weight) { return { "wght": weight } }
    function soften(t) { return t <= 0 ? 0 : t >= 1 ? 1 : t * t * (3 - 2 * t) }
    function dusk(tint, light) { return Qt.hsva(tint[0], Math.min(0.72, tint[1]), light, 1) }
    FontLoader { id: font; source: "font/RedHatDisplay.ttf" }
}
