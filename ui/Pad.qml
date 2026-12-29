pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property string kind: "keys"
    signal action(string what)
    Process {
        running: Service.awake
        command: ["python3", "-I", Quickshell.shellDir + "/pad.py"]
        stdout: SplitParser {
            onRead: line => {
                const [kind, what] = line.split(" ")
                root.kind = kind
                if (what) root.action(what)
            }
        }
    }
}
