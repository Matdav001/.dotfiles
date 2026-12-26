import QtQuick
import QtQuick.Layouts
import "../common"
import "../common/components"
import "../services"

Item {
    id: root

    property bool expanded: false
    signal sessionSelected()

    implicitWidth: triggerPill.implicitWidth
    implicitHeight: triggerPill.implicitHeight

    // Floating Session Dropdown Menu above the trigger pill
    ExpressiveSurface {
        id: menuPopup
        anchors.bottom: triggerPill.top
        anchors.bottomMargin: root.expanded ? Theme.spacing.sm : 0
        anchors.left: parent.left

        width: Math.max(triggerPill.implicitWidth, Math.min(380, menuColumn.implicitWidth + Theme.spacing.sm * 2))
        height: Math.min(360, menuColumn.implicitHeight + Theme.spacing.sm * 2)
        opacity: root.expanded ? 1.0 : 0.0
        scale: root.expanded ? 1.0 : 0.94
        transformOrigin: Item.BottomLeft
        visible: root.expanded || opacity > 0.01
        clip: true

        baseRadius: Theme.shape.largeIncreased
        surfaceColor: Theme.color.surfaceContainerHigh
        outlineColor: Theme.withAlpha(Theme.color.outlineVariant, 0.55)
        outlineWidth: 1

        Behavior on anchors.bottomMargin {
            enabled: Theme.motion.enabled
            SpatialSpring { speed: "fast" }
        }

        Behavior on scale {
            enabled: Theme.motion.enabled
            SpatialSpring { speed: "fast" }
        }

        Behavior on opacity {
            enabled: Theme.motion.enabled
            EffectsSpring { speed: "fast" }
        }

        // Swallow clicks inside the menu surface
        MouseArea {
            anchors.fill: parent
        }

        Flickable {
            anchors.fill: parent
            contentWidth: width
            contentHeight: menuColumn.implicitHeight + Theme.spacing.sm * 2
            interactive: contentHeight > height
            clip: true
            boundsBehavior: Flickable.DragOverBounds

            ColumnLayout {
                id: menuColumn
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: Theme.spacing.sm
                spacing: 4

            Text {
                Layout.fillWidth: true
                Layout.leftMargin: Theme.spacing.sm
                Layout.topMargin: 2
                Layout.bottomMargin: 2
                text: "Desktop Session"
                color: Theme.color.onSurfaceVariant
                font.family: Theme.typography.labelSmall.family
                font.pixelSize: Theme.typography.labelSmall.size
                font.weight: Font.Bold
                font.letterSpacing: 0.4
            }

            Repeater {
                model: SessionModel.sessions

                delegate: ExpressiveSurface {
                    id: sessionItem
                    required property int index
                    required property string name
                    required property string sessionType

                    readonly property bool isCurrent: SessionModel.selectedIndex === sessionItem.index

                    Layout.fillWidth: true
                    implicitWidth: itemRow.implicitWidth + Theme.spacing.md * 2
                    implicitHeight: 42
                    interactive: true
                    active: isCurrent

                    baseRadius: Theme.shape.medium
                    activeRadius: Theme.shape.medium
                    pressedRadius: Theme.shape.small

                    surfaceColor: isCurrent ? Theme.color.secondaryContainer : "transparent"
                    stateColor: isCurrent ? Theme.color.onSecondaryContainer : Theme.color.onSurface

                    onClicked: {
                        SessionModel.selectSession(sessionItem.index);
                        root.expanded = false;
                        root.sessionSelected();
                    }

                    RowLayout {
                        id: itemRow
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacing.md
                        anchors.rightMargin: Theme.spacing.md
                        spacing: Theme.spacing.sm

                        MaterialSymbol {
                            Layout.alignment: Qt.AlignVCenter
                            icon: sessionItem.sessionType === "Wayland" ? "layers" : "desktop_windows"
                            iconSize: 18
                            fill: sessionItem.isCurrent ? 1.0 : 0.0
                            color: sessionItem.isCurrent ? Theme.color.onSecondaryContainer : Theme.color.onSurfaceVariant
                        }

                        Text {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            verticalAlignment: Text.AlignVCenter
                            text: sessionItem.name
                            elide: Text.ElideRight
                            color: sessionItem.isCurrent ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                            font.family: Theme.typography.labelLarge.family
                            font.pixelSize: Theme.typography.labelLarge.size
                            font.weight: sessionItem.isCurrent ? Font.DemiBold : Font.Medium
                        }

                        Text {
                            Layout.alignment: Qt.AlignVCenter
                            verticalAlignment: Text.AlignVCenter
                            text: sessionItem.sessionType
                            color: sessionItem.isCurrent
                                ? Theme.withAlpha(Theme.color.onSecondaryContainer, 0.72)
                                : Theme.color.outline
                            font.family: Theme.typography.labelSmall.family
                            font.pixelSize: Theme.typography.labelSmall.size
                        }

                        MaterialSymbol {
                            Layout.alignment: Qt.AlignVCenter
                            visible: sessionItem.isCurrent
                            icon: "check"
                            iconSize: 16
                            color: Theme.color.onSecondaryContainer
                        }
                    }
                }
            }
        }
    }

    // Bottom-left Trigger Pill
    ExpressiveSurface {
        id: triggerPill
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        implicitHeight: 44
        implicitWidth: triggerRow.implicitWidth + Theme.spacing.md * 2
        clip: true

        interactive: true
        active: root.expanded
        baseRadius: Theme.shape.full
        activeRadius: Theme.shape.large
        pressedRadius: Theme.components.button.s.pressedRadius

        surfaceColor: root.expanded ? Theme.color.primaryContainer : Theme.color.surfaceContainerHigh
        stateColor: root.expanded ? Theme.color.onPrimaryContainer : Theme.color.onSurface
        outlineColor: root.expanded
            ? Theme.withAlpha(Theme.color.primary, 0.45)
            : Theme.withAlpha(Theme.color.outlineVariant, 0.5)
        outlineWidth: 1

        onClicked: root.expanded = !root.expanded

        Behavior on implicitWidth {
            enabled: triggerPill.layoutReady && Theme.motion.enabled
            SpatialSpring { speed: "fast" }
        }

        RowLayout {
            id: triggerRow
            anchors.left: parent.left
            anchors.leftMargin: Theme.spacing.md
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.spacing.sm

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                icon: SessionModel.selectedType === "Wayland" ? "layers" : "desktop_windows"
                iconSize: 18
                fill: 1.0
                color: root.expanded ? Theme.color.onPrimaryContainer : Theme.color.primary
            }

            Text {
                Layout.alignment: Qt.AlignVCenter
                verticalAlignment: Text.AlignVCenter
                text: SessionModel.selectedName
                color: root.expanded ? Theme.color.onPrimaryContainer : Theme.color.onSurface
                font.family: Theme.typography.labelLarge.family
                font.pixelSize: Theme.typography.labelLarge.size
                font.weight: Font.DemiBold
            }

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitHeight: 18
                implicitWidth: badgeLabel.implicitWidth + 10
                radius: Theme.shape.full
                color: root.expanded
                    ? Theme.withAlpha(Theme.color.onPrimaryContainer, 0.14)
                    : Theme.color.secondaryContainer

                Text {
                    id: badgeLabel
                    anchors.centerIn: parent
                    text: SessionModel.selectedType
                    color: root.expanded ? Theme.color.onPrimaryContainer : Theme.color.onSecondaryContainer
                    font.family: Theme.typography.labelSmall.family
                    font.pixelSize: 10
                    font.weight: Font.Bold
                }
            }

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                icon: "expand_less"
                iconSize: 18
                color: root.expanded ? Theme.color.onPrimaryContainer : Theme.color.onSurfaceVariant
                rotation: root.expanded ? 180 : 0

                Behavior on rotation {
                    SpatialSpring { speed: "fast" }
                }
            }
        }
        }
    }
}
