//@ pragma UseQApplication
import QtQuick
import Quickshell
import "common"
import "common/components"

ShellRoot {
    id: root

    FloatingWindow {
        id: settingsWindow
        title: "Shell Settings"
        visible: true
        implicitWidth: 980
        implicitHeight: 700
        minimumSize: Qt.size(720, 500)
        color: Theme.color.surface

        onVisibleChanged: {
            if (!visible) {
                ConfigService.flushSync();
                Qt.quit();
            }
        }

        SettingsView {
            anchors.fill: parent
        }
    }
}
