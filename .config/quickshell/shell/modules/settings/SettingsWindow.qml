import QtQuick
import Quickshell
import "../../common"
import "../../common/components"
import "../../services"

FloatingWindow {
    id: root

    title: "Shell Settings"
    visible: ShellState.settingsOpen
    implicitWidth: 980
    implicitHeight: 700
    minimumSize: Qt.size(720, 500)
    color: Theme.color.surface

    onVisibleChanged: {
        if (!visible && ShellState.settingsOpen)
            ShellState.settingsOpen = false;
    }

    Shortcut {
        sequences: [StandardKey.Cancel]
        onActivated: ShellState.settingsOpen = false
    }

    SettingsView {
        anchors.fill: parent
    }
}
