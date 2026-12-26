import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import "../../common"
import "../../common/components"
import "../../services"

ExpressiveSurface {
    id: root

    readonly property MprisPlayer player: ShellState.activeMediaPlayer

    readonly property bool isPlaying: root.player !== null && root.player.isPlaying
    readonly property bool menuOpen: ShellState.activeBarMenu === "media"
        && QsWindow.window !== null && ShellState.activeMenuScreen === QsWindow.window.screen
    readonly property bool shouldShow: root.player !== null

    function _syncAnchor() {
        if (root.menuOpen)
            ShellState.mediaPillCenterX = root.mapToItem(null, root.width / 2, 0).x;
    }

    onWidthChanged: _syncAnchor()

    visible: root.shouldShow
    active: root.menuOpen
    interactive: true
    acceptWheel: true
    acceptRightClick: true
    clip: true

    implicitHeight: Theme.spacing.pillHeight
    implicitWidth: root.shouldShow ? Math.min(280, mediaRow.implicitWidth + Theme.spacing.sm * 2 + 4) : 0

    // XS (32dp) spec from Theme.components.button.xs
    baseRadius: Theme.shape.full
    activeRadius: Theme.components.button.xs.squareRadius
    pressedRadius: Theme.components.button.xs.pressedRadius

    surfaceColor: root.menuOpen ? Theme.color.primaryContainer : Theme.color.surfaceContainerLow
    stateColor: root.menuOpen ? Theme.color.onPrimaryContainer : Theme.color.onSurface
    outlineColor: root.menuOpen ? "transparent" : Theme.withAlpha(Theme.color.outlineVariant, 0.45)
    outlineWidth: root.menuOpen ? 0 : 1

    readonly property color fgColor: root.menuOpen ? Theme.color.onPrimaryContainer : Theme.color.onSurface
    readonly property color subFgColor: root.menuOpen ? Theme.withAlpha(Theme.color.onPrimaryContainer, 0.8) : Theme.color.onSurfaceVariant

    onClicked: {
        const pos = root.mapToItem(null, root.width / 2, 0);
        ShellState.toggleBarMenu("media", pos.x, QsWindow.window ? QsWindow.window.screen : null);
    }
    onRightClicked: {
        if (root.player && root.player.canTogglePlaying)
            root.player.togglePlaying();
    }
    onWheelScrolled: wheel => {
        if (wheel.angleDelta.y === 0)
            return;
        const delta = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
        AudioService.adjustVolume(delta, true);
    }

    Behavior on implicitWidth {
        enabled: root.layoutReady && Theme.motion.enabled
        SpatialSpring { speed: "fast" }
    }

    MediaWaveBackground {
        anchors.fill: parent
        artUrl: (root.player && root.player.trackArtUrl) ? root.player.trackArtUrl : ""
        playing: root.isPlaying
        audioLevel: AudioService.audioLevel
        cornerRadius: root.radius
        active: root.shouldShow
        waveCycles: 2.0
    }

    RowLayout {
        id: mediaRow
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.spacing.sm + 2
        anchors.rightMargin: Theme.spacing.xs + 2
        spacing: Theme.spacing.xs + 2

        // Mini album art or expressive playing icon badge
        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 22
            implicitHeight: 22
            radius: Theme.shape.small
            color: root.menuOpen ? Theme.color.primary : Theme.color.secondaryContainer
            clip: true

            RoundedImage {
                id: miniArt
                anchors.fill: parent
                source: (root.player && root.player.trackArtUrl) ? root.player.trackArtUrl : ""
                radius: parent.radius
                visible: miniArt.status === Image.Ready
            }

            MaterialSymbol {
                anchors.centerIn: parent
                visible: miniArt.status !== Image.Ready
                icon: root.isPlaying ? "graphic_eq" : "music_note"
                iconSize: 14
                fill: 1.0
                color: root.menuOpen ? Theme.color.onPrimary : Theme.color.onSecondaryContainer
            }
        }

        // Track title
        Text {
            Layout.fillWidth: true
            Layout.maximumWidth: 165
            Layout.alignment: Qt.AlignVCenter
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            maximumLineCount: 1
            text: {
                if (!root.player)
                    return "";
                return root.player.trackTitle || "Unknown Title";
            }
            color: root.fgColor
            font.family: Theme.typography.labelMedium.family
            font.pixelSize: Theme.typography.labelMedium.size
            font.weight: Font.Medium
        }

        // Inline transport buttons
        ExpressiveIconButton {
            Layout.alignment: Qt.AlignVCenter
            size: 24
            iconSize: 16
            sizeSpec: "xs"
            variant: "standard"
            icon: root.isPlaying ? "pause" : "play_arrow"
            active: root.isPlaying
            contentColorOverride: root.menuOpen ? Theme.color.onPrimaryContainer : (root.isPlaying ? Theme.color.primary : Theme.color.onSurface)
            disabled: !root.player || !root.player.canTogglePlaying
            onClicked: {
                if (root.player && root.player.canTogglePlaying)
                    root.player.togglePlaying();
            }
        }

        ExpressiveIconButton {
            Layout.alignment: Qt.AlignVCenter
            size: 22
            iconSize: 15
            sizeSpec: "xs"
            variant: "standard"
            icon: "skip_next"
            contentColorOverride: root.subFgColor
            disabled: !root.player || !root.player.canGoNext
            onClicked: {
                if (root.player && root.player.canGoNext)
                    root.player.next();
            }
        }
    }
}
