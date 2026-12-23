import QtQuick
import QtQuick.Layouts
import "../../common"

RowLayout {
    id: root

    required property var moduleIds
    required property var screen
    required property var parentWindow

    readonly property var _moduleSources: ({
        launcher: "LauncherPill.qml",
        workspaces: "WorkspacesPill.qml",
        activeWindow: "ActiveWindowPill.qml",
        media: "MediaPill.qml",
        clock: "ClockPill.qml",
        systemTray: "SystemTrayPill.qml",
        quickButtons: "QuickButtonsPill.qml",
        status: "StatusPill.qml",
        menuButton: "MenuButtonPill.qml"
    })

    spacing: Theme.spacing.sm

    onXChanged: {
        for (let i = 0; i < moduleRepeater.count; ++i) {
            const ldr = moduleRepeater.itemAt(i);
            if (ldr)
                ldr._syncItemAnchor();
        }
    }

    Repeater {
        id: moduleRepeater
        model: root.moduleIds

        delegate: Loader {
            id: moduleLoader

            required property string modelData

            function _syncItemAnchor() {
                if (item && typeof item._syncAnchor === "function")
                    item._syncAnchor();
            }

            onXChanged: _syncItemAnchor()
            onWidthChanged: _syncItemAnchor()
            onLoaded: Qt.callLater(_syncItemAnchor)

            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: item ? item.implicitWidth : 0
            Layout.preferredHeight: item ? item.implicitHeight : 0
            visible: item !== null && (item.shouldShow === undefined || item.shouldShow)
            source: root._moduleSources[moduleLoader.modelData] || ""

            Binding {
                target: moduleLoader.item
                property: "screen"
                value: root.screen
                when: moduleLoader.status === Loader.Ready && moduleLoader.modelData === "workspaces"
            }

            Binding {
                target: moduleLoader.item
                property: "parentWindow"
                value: root.parentWindow
                when: moduleLoader.status === Loader.Ready && moduleLoader.modelData === "systemTray"
            }
        }
    }
}
