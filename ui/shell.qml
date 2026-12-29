import QtQuick
import Quickshell
import Quickshell.Wayland

ShellRoot {
    LazyLoader { active: Settings.preview; source: "Preview.qml" }
    Variants {
        model: Settings.preview ? [] : Quickshell.screens
        PanelWindow {
            id: panel
            required property var modelData
            readonly property bool main: modelData.name === (Service.output || Quickshell.screens[0].name)
            screen: modelData
            visible: Service.up
            color: "black"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "arcade"
            WlrLayershell.layer: Service.front || !main ? WlrLayer.Overlay : WlrLayer.Bottom
            WlrLayershell.keyboardFocus: Service.front && main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            Loader { anchors.fill: parent; active: panel.main; focus: true; sourceComponent: Stage {} }
        }
    }
}
