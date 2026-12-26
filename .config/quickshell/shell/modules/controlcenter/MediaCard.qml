import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import "../../common"
import "../../common/components"
import "../../services"

ExpressiveSurface {
    id: root

    property bool cardActive: true
    readonly property MprisPlayer player: ShellState.activeMediaPlayer

    visible: root.player !== null
    Layout.fillWidth: true
    implicitHeight: root.player ? 96 : 0

    baseRadius: Theme.shape.extraLarge
    surfaceColor: Theme.color.surfaceContainerHigh
    outlineColor: Theme.withAlpha(Theme.color.outlineVariant, 0.4)
    outlineWidth: 1

    MediaWaveBackground {
        anchors.fill: parent
        artUrl: (root.player && root.player.trackArtUrl) ? root.player.trackArtUrl : ""
        playing: root.cardActive && root.player !== null && root.player.isPlaying
        audioLevel: AudioService.audioLevel
        cornerRadius: root.radius
        active: root.cardActive
        waveCycles: 1.3
        amplitudeScale: 0.45
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: Theme.spacing.md
        spacing: Theme.spacing.md

        // Album art or Expressive fallback icon container
        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 64
            implicitHeight: 64
            radius: Theme.shape.large
            color: Theme.color.secondaryContainer
            clip: true

            RoundedImage {
                id: artImage
                anchors.fill: parent
                source: (root.player && root.player.trackArtUrl) ? root.player.trackArtUrl : ""
                sourceSize: Qt.size(128, 128)
                radius: parent.radius
                visible: artImage.status === Image.Ready
            }

            MaterialSymbol {
                anchors.centerIn: parent
                visible: artImage.status !== Image.Ready
                icon: "music_note"
                iconSize: 28
                fill: 1.0
                color: Theme.color.onSecondaryContainer
            }
        }

        // Track metadata
        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            Text {
                Layout.fillWidth: true
                text: (root.player && root.player.identity) ? root.player.identity : "Media"
                elide: Text.ElideRight
                maximumLineCount: 1
                color: Theme.color.primary
                font.family: Theme.typography.labelSmall.family
                font.pixelSize: Theme.typography.labelSmall.size
                font.weight: Font.Bold
            }

            Text {
                Layout.fillWidth: true
                text: (root.player && root.player.trackTitle) ? root.player.trackTitle : "Unknown Title"
                elide: Text.ElideRight
                maximumLineCount: 1
                color: Theme.color.onSurface
                font.family: Theme.typography.titleSmall.family
                font.pixelSize: Theme.typography.titleSmall.size
                font.weight: Font.DemiBold
            }

            Text {
                Layout.fillWidth: true
                text: (root.player && root.player.trackArtist) ? root.player.trackArtist : "Unknown Artist"
                elide: Text.ElideRight
                maximumLineCount: 1
                color: Theme.color.onSurfaceVariant
                font.family: Theme.typography.bodySmall.family
                font.pixelSize: Theme.typography.bodySmall.size
            }
        }

        // Transport controls
        RowLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: 6

            ExpressiveIconButton {
                Layout.alignment: Qt.AlignVCenter
                size: 34
                iconSize: 20
                icon: "skip_previous"
                variant: "standard"
                disabled: !root.player || !root.player.canControl || !root.player.canGoPrevious
                onClicked: {
                    if (root.player)
                        root.player.previous();
                }
            }

            ExpressiveIconButton {
                Layout.alignment: Qt.AlignVCenter
                size: 42
                iconSize: 22
                icon: (root.player && root.player.isPlaying) ? "pause" : "play_arrow"
                active: root.player !== null && root.player.isPlaying
                variant: "filled"
                disabled: !root.player || !root.player.canControl || !root.player.canTogglePlaying
                onClicked: {
                    if (root.player)
                        root.player.togglePlaying();
                }
            }

            ExpressiveIconButton {
                Layout.alignment: Qt.AlignVCenter
                size: 34
                iconSize: 20
                icon: "skip_next"
                variant: "standard"
                disabled: !root.player || !root.player.canControl || !root.player.canGoNext
                onClicked: {
                    if (root.player)
                        root.player.next();
                }
            }
        }
    }
}
