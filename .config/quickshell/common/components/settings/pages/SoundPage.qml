import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import "../../.."
import "../.."
import ".."

ColumnLayout {
    id: page
    required property var backend

    readonly property PwNode defaultSink: Pipewire.defaultAudioSink
    readonly property PwNode defaultSource: Pipewire.defaultAudioSource

    PwObjectTracker {
        objects: Pipewire.nodes ? Pipewire.nodes.values : []
    }

    readonly property var outputSinks: {
        const list = Pipewire.nodes ? Pipewire.nodes.values : [];
        const out = [];
        for (let i = 0; i < list.length; ++i) {
            const n = list[i];
            if (n && n.isSink && !n.isStream && n.audio !== null)
                out.push(n);
        }
        return out;
    }

    readonly property var inputSources: {
        const list = Pipewire.nodes ? Pipewire.nodes.values : [];
        const out = [];
        for (let i = 0; i < list.length; ++i) {
            const n = list[i];
            if (n && !n.isSink && !n.isStream && n.audio !== null)
                out.push(n);
        }
        return out;
    }

    readonly property var appStreams: {
        const list = Pipewire.nodes ? Pipewire.nodes.values : [];
        const out = [];
        for (let i = 0; i < list.length; ++i) {
            const n = list[i];
            if (n && n.isStream && n.audio !== null)
                out.push(n);
        }
        return out;
    }

    function _safePct(node) {
        if (!node || !node.ready || !node.audio)
            return 0;
        const v = node.audio.volume;
        return Number.isFinite(v) ? Math.round(Math.max(0.0, Math.min(1.0, v)) * 100) : 0;
    }

    component AudioNodeRow: ExpressiveSurface {
        id: nodeRow
        required property PwNode node
        required property bool isDefault
        required property string deviceIcon
        signal selected(PwNode targetNode)

        Layout.fillWidth: true
        implicitHeight: 42
        interactive: true
        active: nodeRow.isDefault
        baseRadius: Theme.shape.medium
        activeRadius: Theme.shape.medium
        surfaceColor: nodeRow.isDefault ? Theme.color.secondaryContainer : Theme.color.surfaceContainerHigh
        stateColor: nodeRow.isDefault ? Theme.color.onSecondaryContainer : Theme.color.onSurface

        onClicked: nodeRow.selected(nodeRow.node)

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.spacing.md
            anchors.rightMargin: Theme.spacing.md
            spacing: Theme.spacing.sm

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                icon: nodeRow.deviceIcon
                iconSize: 17
                fill: nodeRow.isDefault ? 1.0 : 0.0
                color: nodeRow.isDefault ? Theme.color.onSecondaryContainer : Theme.color.onSurfaceVariant
            }

            Text {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: nodeRow.node ? (nodeRow.node.description || nodeRow.node.name) : ""
                color: nodeRow.isDefault ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                font.family: Theme.typography.bodyMedium.family
                font.pixelSize: Theme.typography.bodyMedium.size
                font.weight: nodeRow.isDefault ? Font.Bold : Font.Medium
            }

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                visible: nodeRow.isDefault
                icon: "check"
                iconSize: 16
                color: Theme.color.onSecondaryContainer
            }
        }
    }

    spacing: Theme.spacing.md

    SettingCard {
        title: "Audio Output"

        ToggleRow {
            title: "Mute Output"
            subtitle: page.defaultSink ? (page.defaultSink.description || page.defaultSink.name) : "No output device"
            controlEnabled: page.defaultSink !== null && page.defaultSink.ready && page.defaultSink.audio !== null
            checkedValue: Boolean(page.defaultSink && page.defaultSink.ready && page.defaultSink.audio && page.defaultSink.audio.muted)
            onSwitchToggled: newState => {
                if (page.defaultSink && page.defaultSink.ready && page.defaultSink.audio)
                    page.defaultSink.audio.muted = newState;
            }
        }

        SliderRow {
            title: "Output Volume"
            fromValue: 0
            toValue: 100
            controlEnabled: page.defaultSink !== null && page.defaultSink.ready && page.defaultSink.audio !== null
            currentValue: page._safePct(page.defaultSink)
            unitSuffix: "%"
            onValueChangedByUser: val => {
                if (page.defaultSink && page.defaultSink.ready && page.defaultSink.audio) {
                    if (page.defaultSink.audio.muted && val > 0)
                        page.defaultSink.audio.muted = false;
                    page.defaultSink.audio.volume = val / 100.0;
                }
            }
        }

        Repeater {
            model: page.outputSinks

            delegate: AudioNodeRow {
                required property PwNode modelData
                node: modelData
                isDefault: page.defaultSink === modelData
                deviceIcon: "volume_up"
                onSelected: targetNode => {
                    Pipewire.preferredDefaultAudioSink = targetNode;
                }
            }
        }
    }

    SettingCard {
        title: "Audio Input (Microphone)"

        ToggleRow {
            title: "Mute Microphone"
            subtitle: page.defaultSource ? (page.defaultSource.description || page.defaultSource.name) : "No input device"
            controlEnabled: page.defaultSource !== null && page.defaultSource.ready && page.defaultSource.audio !== null
            checkedValue: Boolean(page.defaultSource && page.defaultSource.ready && page.defaultSource.audio && page.defaultSource.audio.muted)
            onSwitchToggled: newState => {
                if (page.defaultSource && page.defaultSource.ready && page.defaultSource.audio)
                    page.defaultSource.audio.muted = newState;
            }
        }

        SliderRow {
            title: "Input Volume"
            fromValue: 0
            toValue: 100
            controlEnabled: page.defaultSource !== null && page.defaultSource.ready && page.defaultSource.audio !== null
            currentValue: page._safePct(page.defaultSource)
            unitSuffix: "%"
            onValueChangedByUser: val => {
                if (page.defaultSource && page.defaultSource.ready && page.defaultSource.audio) {
                    if (page.defaultSource.audio.muted && val > 0)
                        page.defaultSource.audio.muted = false;
                    page.defaultSource.audio.volume = val / 100.0;
                }
            }
        }

        Repeater {
            model: page.inputSources

            delegate: AudioNodeRow {
                required property PwNode modelData
                node: modelData
                isDefault: page.defaultSource === modelData
                deviceIcon: "mic"
                onSelected: targetNode => {
                    Pipewire.preferredDefaultAudioSource = targetNode;
                }
            }
        }
    }

    SettingCard {
        visible: page.appStreams.length > 0
        title: "Application Volume Mixer"

        Repeater {
            model: page.appStreams

            delegate: SliderRow {
                id: streamSlider
                required property PwNode modelData
                title: streamSlider.modelData ? (streamSlider.modelData.description || streamSlider.modelData.name || "App Stream") : ""
                fromValue: 0
                toValue: 100
                currentValue: page._safePct(streamSlider.modelData)
                unitSuffix: "%"
                onValueChangedByUser: val => {
                    if (streamSlider.modelData && streamSlider.modelData.ready && streamSlider.modelData.audio)
                        streamSlider.modelData.audio.volume = val / 100.0;
                }
            }
        }
    }

    SettingCard {
        visible: Mpris.players.values.length > 0
        title: "Active Media Players"

        Repeater {
            model: Mpris.players

            delegate: ExpressiveSurface {
                id: playerRow
                required property MprisPlayer modelData

                Layout.fillWidth: true
                implicitHeight: 48
                baseRadius: Theme.shape.medium
                surfaceColor: Theme.color.surfaceContainerHigh

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacing.md
                    anchors.rightMargin: Theme.spacing.sm
                    spacing: Theme.spacing.sm

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 1

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: playerRow.modelData.trackTitle || playerRow.modelData.identity || "Media"
                            color: Theme.color.onSurface
                            font.family: Theme.typography.bodyMedium.family
                            font.pixelSize: Theme.typography.bodyMedium.size
                            font.weight: Font.Medium
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: text !== ""
                            elide: Text.ElideRight
                            text: {
                                if (playerRow.modelData.trackArtist)
                                    return playerRow.modelData.trackArtist;
                                return playerRow.modelData.trackTitle ? (playerRow.modelData.identity || "") : "";
                            }
                            color: Theme.color.onSurfaceVariant
                            font.family: Theme.typography.labelSmall.family
                            font.pixelSize: Theme.typography.labelSmall.size
                        }
                    }

                    ExpressiveIconButton {
                        Layout.alignment: Qt.AlignVCenter
                        size: 32
                        iconSize: 18
                        icon: playerRow.modelData.isPlaying ? "pause" : "play_arrow"
                        variant: "tonal"
                        disabled: !playerRow.modelData.canTogglePlaying
                        onClicked: playerRow.modelData.togglePlaying()
                    }
                }
            }
        }
    }
}
