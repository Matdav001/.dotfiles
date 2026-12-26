import QtQuick
import QtQuick.Layouts
import "../../common"
import "../../common/components"
import "../../services"

ExpressiveSurface {
    id: root

    Layout.fillWidth: true
    implicitHeight: slidersCol.implicitHeight + Theme.spacing.lg * 2
    baseRadius: Theme.shape.extraLarge
    surfaceColor: Theme.color.surfaceContainerHigh
    outlineColor: Theme.withAlpha(Theme.color.outlineVariant, 0.4)
    outlineWidth: 1

    ColumnLayout {
        id: slidersCol
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.spacing.lg
        spacing: Theme.spacing.md

        // Audio Output Volume Row
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.md

            ExpressiveIconButton {
                Layout.alignment: Qt.AlignVCenter
                size: 36
                iconSize: 20
                icon: AudioService.volumeIcon
                active: !AudioService.muted
                disabled: !AudioService.ready
                variant: "tonal"
                onClicked: AudioService.toggleMute(false)
            }

            ExpressiveSlider {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                enabled: AudioService.ready
                value: AudioService.muted ? 0.0 : AudioService.volume
                activeTrackColor: AudioService.muted ? Theme.color.outline : Theme.color.primary
                thumbColor: AudioService.muted ? Theme.color.outline : Theme.color.primary
                onMoved: val => AudioService.setVolume(val, false)
            }

            Text {
                Layout.preferredWidth: 46
                Layout.minimumWidth: 46
                Layout.alignment: Qt.AlignVCenter
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignRight
                verticalAlignment: Text.AlignVCenter
                text: AudioService.muted ? "Mute" : (AudioService.percentage + "%")
                color: Theme.color.onSurface
                font.family: Theme.typography.labelMedium.family
                font.pixelSize: Theme.typography.labelMedium.size
                font.weight: Font.DemiBold
                font.features: Theme.typography.tabularNums
            }
        }

        // Backlight Brightness Row (hidden on desktops without backlight hardware)
        RowLayout {
            visible: BrightnessService.available
            Layout.fillWidth: true
            spacing: Theme.spacing.md

            ExpressiveIconButton {
                Layout.alignment: Qt.AlignVCenter
                size: 36
                iconSize: 20
                icon: BrightnessService.brightnessIcon
                active: true
                variant: "tonal"
                onClicked: {
                    const next = BrightnessService.brightness > 0.5 ? 0.25 : 0.85;
                    BrightnessService.setBrightness(next, false);
                }
            }

            ExpressiveSlider {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                value: BrightnessService.brightness
                activeTrackColor: Theme.color.tertiary
                thumbColor: Theme.color.tertiary
                onMoved: val => BrightnessService.setBrightness(val, false)
            }

            Text {
                Layout.preferredWidth: 46
                Layout.minimumWidth: 46
                Layout.alignment: Qt.AlignVCenter
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignRight
                verticalAlignment: Text.AlignVCenter
                text: BrightnessService.percentage + "%"
                color: Theme.color.onSurface
                font.family: Theme.typography.labelMedium.family
                font.pixelSize: Theme.typography.labelMedium.size
                font.weight: Font.DemiBold
                font.features: Theme.typography.tabularNums
            }
        }
    }
}
