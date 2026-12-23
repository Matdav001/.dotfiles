import QtQuick
import QtQuick.Layouts
import "../common"
import "../common/components"
import "../services"

RowLayout {
    id: root

    spacing: Theme.spacing.sm

    Repeater {
        model: UserModel.users

        delegate: ExpressiveSurface {
            id: userPill
            required property string username
            required property string displayName
            required property string initials
            required property string avatarPath
            required property string facePath

            readonly property bool isSelected: GreeterService.selectedUser === userPill.username

            active: isSelected
            interactive: true
            implicitHeight: 48
            implicitWidth: pillRow.implicitWidth + Theme.spacing.md * 2

            // S (48dp) spec from Theme.components.button.s
            baseRadius: Theme.shape.full
            activeRadius: Theme.components.button.s.squareRadius
            pressedRadius: Theme.components.button.s.pressedRadius

            surfaceColor: isSelected ? Theme.color.primaryContainer : Theme.color.surfaceContainerHighest
            outlineColor: isSelected ? Theme.color.primary : "transparent"
            outlineWidth: isSelected ? 2 : 0

            onClicked: GreeterService.selectUser(userPill.username)

            Behavior on implicitWidth {
                enabled: userPill._layoutReady
                SpatialSpring { speed: "fast" }
            }

            RowLayout {
                id: pillRow
                anchors.centerIn: parent
                spacing: Theme.spacing.sm

                // Avatar circle / squircle
                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 32
                    implicitHeight: 32
                    property real _targetRadius: userPill.isSelected ? Theme.components.button.xs.pressedRadius : height / 2
                    Behavior on _targetRadius {
                        enabled: userPill._layoutReady
                        SpatialSpring { speed: "fast" }
                    }
                    radius: Math.max(0, Math.min(height / 2, _targetRadius))
                    color: userPill.isSelected ? Theme.color.primary : Theme.color.secondaryContainer
                    clip: true

                    Text {
                        anchors.centerIn: parent
                        text: userPill.initials
                        color: userPill.isSelected ? Theme.color.onPrimary : Theme.color.onSecondaryContainer
                        font.family: Theme.typography.labelLarge.family
                        font.pixelSize: Theme.typography.labelLarge.size
                        font.weight: Font.Bold
                    }
                }

                ColumnLayout {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0

                    Text {
                        text: userPill.displayName
                        color: userPill.isSelected ? Theme.color.onPrimaryContainer : Theme.color.onSurface
                        font.family: Theme.typography.labelLarge.family
                        font.pixelSize: Theme.typography.labelLarge.size
                        font.weight: userPill.isSelected ? Font.Bold : Font.Medium
                    }

                    Text {
                        visible: userPill.isSelected && userPill.displayName !== userPill.username
                        text: "@" + userPill.username
                        color: Theme.withAlpha(Theme.color.onPrimaryContainer, 0.78)
                        font.family: Theme.typography.labelSmall.family
                        font.pixelSize: Theme.typography.labelSmall.size
                    }
                }
            }
        }
    }
}
