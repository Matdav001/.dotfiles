import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../common"

PanelWindow {
    id: root

    required property ShellScreen modelData
    screen: root.modelData

    WlrLayershell.namespace: "quickshell-bar"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: Theme.spacing.barHeight + Theme.spacing.barMarginTop
    exclusiveZone: Theme.spacing.barHeight + Theme.spacing.barMarginTop
    color: "transparent"

    Item {
        id: barContainer
        anchors.fill: parent
        anchors.topMargin: Theme.spacing.barMarginTop
        anchors.leftMargin: Theme.spacing.barMarginHorizontal
        anchors.rightMargin: Theme.spacing.barMarginHorizontal

        readonly property real sideMaxWidth: centerSection.implicitWidth > 0
            ? Math.max(0, (barContainer.width - centerSection.width) / 2 - Theme.spacing.sm)
            : Math.max(0, barContainer.width / 2 - Theme.spacing.sm / 2)

        // Left Cluster
        BarSection {
            id: leftSection
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, barContainer.sideMaxWidth)
            clip: implicitWidth > barContainer.sideMaxWidth
            moduleIds: (ConfigService.barModules && ConfigService.barModules.left) ? ConfigService.barModules.left : []
            screen: root.screen
            parentWindow: root
        }

        // Center Cluster
        BarSection {
            id: centerSection
            anchors.centerIn: parent
            width: Math.min(implicitWidth, Math.max(0, barContainer.width * 0.5))
            clip: implicitWidth > width
            moduleIds: (ConfigService.barModules && ConfigService.barModules.center) ? ConfigService.barModules.center : []
            screen: root.screen
            parentWindow: root
        }

        // Right Cluster (clips inner/leftmost pills first so rightmost status/menuButton remain visible)
        Item {
            id: rightClipper
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(rightSection.implicitWidth, barContainer.sideMaxWidth)
            height: rightSection.implicitHeight
            clip: rightSection.implicitWidth > barContainer.sideMaxWidth

            BarSection {
                id: rightSection
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                moduleIds: (ConfigService.barModules && ConfigService.barModules.right) ? ConfigService.barModules.right : []
                screen: root.screen
                parentWindow: root
            }
        }
    }
}
