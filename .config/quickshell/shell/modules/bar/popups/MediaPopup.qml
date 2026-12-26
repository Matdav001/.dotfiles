import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import "../../../common"
import "../../../common/components"
import "../../../services"

Item {
    id: root

    property bool isOpen: false
    readonly property int popupWidth: 360
    readonly property string anchorSection: ConfigService.moduleSection("media") || "left"
    readonly property real anchorX: ShellState.mediaPillCenterX

    readonly property var playerList: ShellState.mediaPlayers
    readonly property MprisPlayer activePlayer: ShellState.activeMediaPlayer

    implicitHeight: mediaCol.implicitHeight + Theme.spacing.md * 2

    function formatTime(sec) {
        if (!sec || sec < 0 || !isFinite(sec))
            return "0:00";
        const total = Math.floor(sec);
        const m = Math.floor(total / 60);
        const s = total % 60;
        return m + ":" + (s < 10 ? "0" + s : s);
    }

    function seekBy(deltaSec) {
        const p = root.activePlayer;
        if (!p || !p.canSeek)
            return;
        const cur = isFinite(p.position) ? p.position : 0;
        const maxPos = (isFinite(p.length) && p.length > 0) ? p.length : (cur + Math.max(0, deltaSec));
        p.position = Math.max(0, Math.min(maxPos, cur + deltaSec));
        p.positionChanged();
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.isOpen
            && root.activePlayer !== null
            && root.activePlayer.isPlaying
            && root.activePlayer.positionSupported
        onTriggered: {
            if (root.activePlayer)
                root.activePlayer.positionChanged();
        }
    }

    MediaWaveBackground {
        anchors.fill: parent
        artUrl: (root.activePlayer && root.activePlayer.trackArtUrl) ? root.activePlayer.trackArtUrl : ""
        playing: root.isOpen && root.activePlayer !== null && root.activePlayer.isPlaying
        audioLevel: AudioService.audioLevel
        cornerRadius: Theme.shape.extraLarge
        active: root.isOpen
        waveCycles: 1.3
        amplitudeScale: 0.35
    }

    ColumnLayout {
        id: mediaCol
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.spacing.md
        spacing: Theme.spacing.md

        // Header
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.spacing.xs
            spacing: Theme.spacing.sm

            MaterialSymbol {
                icon: "queue_music"
                iconSize: 18
                fill: 1.0
                color: Theme.color.primary
            }

            Text {
                Layout.fillWidth: true
                text: "Now Playing"
                color: Theme.color.onSurface
                font.family: Theme.typography.titleSmall.family
                font.pixelSize: Theme.typography.titleSmall.size
                font.weight: Font.Bold
            }

            ExpressiveIconButton {
                size: 28
                iconSize: 16
                sizeSpec: "xs"
                variant: "standard"
                icon: "close"
                onClicked: ShellState.closeAllPopups()
            }
        }

        // Player switcher chips when multiple players exist
        Flow {
            Layout.fillWidth: true
            spacing: Theme.spacing.xs
            visible: root.playerList.length > 1

            Repeater {
                model: root.playerList.length

                delegate: ExpressiveSurface {
                    id: playerChip
                    required property int index
                    readonly property var p: root.playerList[playerChip.index]
                    readonly property bool isSelected: root.activePlayer === playerChip.p

                    interactive: true
                    active: playerChip.isSelected
                    implicitHeight: 28
                    implicitWidth: chipRow.implicitWidth + Theme.spacing.md

                    baseRadius: Theme.shape.full
                    activeRadius: Theme.shape.small
                    surfaceColor: playerChip.isSelected ? Theme.color.secondaryContainer : Theme.color.surfaceContainerHigh
                    stateColor: playerChip.isSelected ? Theme.color.onSecondaryContainer : Theme.color.onSurfaceVariant

                    onClicked: ShellState.selectMediaPlayer(playerChip.p)

                    RowLayout {
                        id: chipRow
                        anchors.centerIn: parent
                        spacing: Theme.spacing.xs

                        MaterialSymbol {
                            icon: (playerChip.p && playerChip.p.isPlaying) ? "play_arrow" : "music_note"
                            iconSize: 14
                            fill: 1.0
                            color: playerChip.isSelected ? Theme.color.onSecondaryContainer : Theme.color.onSurfaceVariant
                        }

                        Text {
                            text: (playerChip.p && playerChip.p.identity) ? playerChip.p.identity : ("Player " + (playerChip.index + 1))
                            color: playerChip.isSelected ? Theme.color.onSecondaryContainer : Theme.color.onSurfaceVariant
                            font.family: Theme.typography.labelSmall.family
                            font.pixelSize: Theme.typography.labelSmall.size
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }

        // Empty state
        Text {
            visible: root.activePlayer === null
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: "No active media players"
            color: Theme.color.onSurfaceVariant
            font.family: Theme.typography.bodyMedium.family
            font.pixelSize: Theme.typography.bodyMedium.size
        }

        // Active player details
        RowLayout {
            visible: root.activePlayer !== null
            Layout.fillWidth: true
            spacing: Theme.spacing.md

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 72
                implicitHeight: 72
                radius: Theme.shape.large
                color: Theme.color.secondaryContainer
                clip: true

                RoundedImage {
                    id: subArt
                    anchors.fill: parent
                    source: (root.activePlayer && root.activePlayer.trackArtUrl) ? root.activePlayer.trackArtUrl : ""
                    radius: parent.radius
                    visible: subArt.status === Image.Ready
                }

                MaterialSymbol {
                    anchors.centerIn: parent
                    visible: subArt.status !== Image.Ready
                    icon: "music_note"
                    iconSize: 32
                    fill: 1.0
                    color: Theme.color.onSecondaryContainer
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 72
                Layout.alignment: Qt.AlignVCenter
                spacing: Theme.spacing.xxs

                Text {
                    Layout.fillWidth: true
                    text: (root.activePlayer && root.activePlayer.identity) ? root.activePlayer.identity : "Media"
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    color: Theme.color.primary
                    font.family: Theme.typography.labelSmall.family
                    font.pixelSize: Theme.typography.labelSmall.size
                    font.weight: Font.Bold
                }

                Text {
                    Layout.fillWidth: true
                    text: (root.activePlayer && root.activePlayer.trackTitle) ? root.activePlayer.trackTitle : "Unknown Title"
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    color: Theme.color.onSurface
                    font.family: Theme.typography.titleSmall.family
                    font.pixelSize: Theme.typography.titleSmall.size
                    font.weight: Font.DemiBold
                }

                Text {
                    Layout.fillWidth: true
                    text: (root.activePlayer && root.activePlayer.trackArtist) ? root.activePlayer.trackArtist : "Unknown Artist"
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    color: Theme.color.onSurfaceVariant
                    font.family: Theme.typography.bodySmall.family
                    font.pixelSize: Theme.typography.bodySmall.size
                }

                Text {
                    Layout.fillWidth: true
                    opacity: (root.activePlayer && root.activePlayer.trackAlbum) ? 1.0 : 0.0
                    text: (root.activePlayer && root.activePlayer.trackAlbum) ? root.activePlayer.trackAlbum : " "
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    color: Theme.withAlpha(Theme.color.onSurfaceVariant, 0.75)
                    font.family: Theme.typography.labelSmall.family
                    font.pixelSize: Theme.typography.labelSmall.size
                }
            }
        }

        // Progress bar
        ColumnLayout {
            id: progressCol
            readonly property bool hasLength: root.activePlayer !== null
                && isFinite(root.activePlayer.length)
                && root.activePlayer.length > 0
            visible: root.activePlayer !== null
            Layout.fillWidth: true
            spacing: Theme.spacing.xs

            ExpressiveSlider {
                Layout.fillWidth: true
                trackHeight: 4
                handleHeight: 20
                wavy: true
                live: false
                enabled: progressCol.hasLength && root.activePlayer !== null && root.activePlayer.canSeek
                opacity: progressCol.hasLength ? 1.0 : 0.45
                playing: root.isOpen && root.activePlayer !== null && root.activePlayer.isPlaying
                value: {
                    const p = root.activePlayer;
                    if (!progressCol.hasLength || !p || !isFinite(p.position))
                        return 0.0;
                    return Math.max(0.0, Math.min(1.0, p.position / p.length));
                }
                onMoved: newValue => {
                    const p = root.activePlayer;
                    if (p && p.canSeek && progressCol.hasLength) {
                        p.position = newValue * p.length;
                        p.positionChanged();
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: {
                        const p = root.activePlayer;
                        if (!p || !p.positionSupported || !isFinite(p.position) || p.position < 0)
                            return "--:--";
                        return root.formatTime(p.position);
                    }
                    color: Theme.color.onSurfaceVariant
                    font.family: Theme.typography.labelSmall.family
                    font.pixelSize: Theme.typography.labelSmall.size
                    font.features: Theme.typography.tabularNums
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: progressCol.hasLength ? root.formatTime(root.activePlayer.length) : "--:--"
                    color: Theme.color.onSurfaceVariant
                    font.family: Theme.typography.labelSmall.family
                    font.pixelSize: Theme.typography.labelSmall.size
                    font.features: Theme.typography.tabularNums
                }
            }
        }

        // Transport controls
        RowLayout {
            visible: root.activePlayer !== null
            Layout.fillWidth: true
            spacing: Theme.spacing.sm

            Item { Layout.fillWidth: true }

            ExpressiveIconButton {
                visible: root.activePlayer !== null && root.activePlayer.shuffleSupported
                size: 32
                iconSize: 17
                sizeSpec: "xs"
                variant: (root.activePlayer && root.activePlayer.shuffle) ? "tonal" : "standard"
                active: root.activePlayer !== null && root.activePlayer.shuffle
                icon: "shuffle"
                contentColorOverride: (root.activePlayer && root.activePlayer.shuffle) ? Theme.color.primary : Theme.color.onSurfaceVariant
                onClicked: {
                    if (root.activePlayer && root.activePlayer.shuffleSupported)
                        root.activePlayer.shuffle = !root.activePlayer.shuffle;
                }
            }

            ExpressiveIconButton {
                size: 38
                iconSize: 22
                variant: "tonal"
                icon: "replay_10"
                disabled: !root.activePlayer || !root.activePlayer.canSeek
                onClicked: root.seekBy(-10)
            }

            ExpressiveIconButton {
                size: 38
                iconSize: 22
                variant: "tonal"
                icon: "skip_previous"
                disabled: !root.activePlayer || !root.activePlayer.canGoPrevious
                onClicked: {
                    if (root.activePlayer)
                        root.activePlayer.previous();
                }
            }

            ExpressiveIconButton {
                size: 48
                iconSize: 26
                variant: "filled"
                icon: (root.activePlayer && root.activePlayer.isPlaying) ? "pause" : "play_arrow"
                active: root.activePlayer !== null && root.activePlayer.isPlaying
                disabled: !root.activePlayer || !root.activePlayer.canTogglePlaying
                onClicked: {
                    if (root.activePlayer)
                        root.activePlayer.togglePlaying();
                }
            }

            ExpressiveIconButton {
                size: 38
                iconSize: 22
                variant: "tonal"
                icon: "skip_next"
                disabled: !root.activePlayer || !root.activePlayer.canGoNext
                onClicked: {
                    if (root.activePlayer)
                        root.activePlayer.next();
                }
            }

            ExpressiveIconButton {
                size: 38
                iconSize: 22
                variant: "tonal"
                icon: "forward_10"
                disabled: !root.activePlayer || !root.activePlayer.canSeek
                onClicked: root.seekBy(10)
            }

            ExpressiveIconButton {
                visible: root.activePlayer !== null && root.activePlayer.loopSupported
                readonly property bool isLooping: root.activePlayer !== null && root.activePlayer.loopState !== MprisLoopState.None
                size: 32
                iconSize: 17
                sizeSpec: "xs"
                variant: isLooping ? "tonal" : "standard"
                active: isLooping
                icon: (root.activePlayer && root.activePlayer.loopState === MprisLoopState.Track) ? "repeat_one" : "repeat"
                contentColorOverride: isLooping ? Theme.color.primary : Theme.color.onSurfaceVariant
                onClicked: {
                    const p = root.activePlayer;
                    if (!p || !p.loopSupported)
                        return;
                    if (p.loopState === MprisLoopState.None)
                        p.loopState = MprisLoopState.Playlist;
                    else if (p.loopState === MprisLoopState.Playlist)
                        p.loopState = MprisLoopState.Track;
                    else
                        p.loopState = MprisLoopState.None;
                }
            }

            Item { Layout.fillWidth: true }
        }
    }
}
