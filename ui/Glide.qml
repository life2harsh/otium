import QtQuick

FrameAnimation {
    id: root
    property real aim: 0
    property real value: 0
    property real speed: 0
    property real pull: 170
    property real damp: 1
    function from(start) { value = start; speed = 0; wake() }
    function settle() { value = aim; speed = 0; stop() }
    function wake() { if (Settings.calm) settle(); else if (value !== aim) start() }
    onAimChanged: wake()
    Component.onCompleted: settle()
    onTriggered: {
        let at = value, v = speed, left = Math.min(frameTime || 0.016, 0.05)
        for (; left > 0; left -= 0.004) {
            const dt = Math.min(left, 0.004)
            v += (pull * (aim - at) - 2 * damp * Math.sqrt(pull) * v) * dt
            at += v * dt
        }
        speed = v
        if (Math.abs(aim - at) < 0.0006 && Math.abs(v) < 0.006) settle()
        else value = at
    }
}
