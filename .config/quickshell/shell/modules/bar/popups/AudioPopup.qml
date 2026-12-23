import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import "../../../common"
import "../../../common/components"
import "../../../services"

Item {
    id: root

    property bool isOpen: true
    readonly property int popupWidth: 340
    readonly property string anchorSection: ConfigService.moduleSection("status") || "right"
    readonly property real anchorX: ShellState.barMenuAnchorX

    implicitHeight: audioMenuCol.implicitHeight + Theme.spacing.md * 2

    ColumnLayout {
        id: audioMenuCol
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.spacing.md
        spacing: Theme.spacing.sm

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.spacing.xs
            spacing: Theme.spacing.xs

            MaterialSymbol {
                icon: AudioService.volumeIcon
                iconSize: 18
                fill: 1.0
                color: Theme.color.primary
            }

            Text {
                Layout.fillWidth: true
                text: "Audio"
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
                icon: "open_in_new"
                onClicked: {
                    ShellState.closeAllPopups();
                    Quickshell.execDetached(["pavucontrol"]);
                }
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

        // Output Volume slider
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.sm

            ExpressiveIconButton {
                Layout.alignment: Qt.AlignVCenter
                size: 32
                iconSize: 17
                sizeSpec: "xs"
                variant: AudioService.muted ? "filled" : "tonal"
                active: AudioService.muted
                icon: AudioService.volumeIcon
                containerColorOverride: AudioService.muted ? Theme.color.error : "transparent"
                contentColorOverride: AudioService.muted ? Theme.color.onError : Theme.color.onSecondaryContainer
                onClicked: AudioService.toggleMute(false)
            }

            ExpressiveSlider {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                value: AudioService.muted ? 0.0 : AudioService.volume
                onMoved: newVal => AudioService.setVolume(newVal, false)
            }

            Text {
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: 38
                horizontalAlignment: Text.AlignRight
                text: AudioService.muted ? "Mute" : (AudioService.percentage + "%")
                color: AudioService.muted ? Theme.color.error : Theme.color.onSurfaceVariant
                font.family: Theme.typography.labelMedium.family
                font.pixelSize: Theme.typography.labelMedium.size
                font.features: Theme.typography.tabularNums
            }
        }

        // Input / Mic slider
        RowLayout {
            Layout.fillWidth: true
            visible: AudioService.source !== null && AudioService.source.audio !== null
            spacing: Theme.spacing.sm

            ExpressiveIconButton {
                Layout.alignment: Qt.AlignVCenter
                size: 32
                iconSize: 17
                sizeSpec: "xs"
                variant: AudioService.micMuted ? "filled" : "tonal"
                active: AudioService.micMuted
                icon: AudioService.micIcon
                containerColorOverride: AudioService.micMuted ? Theme.color.error : "transparent"
                contentColorOverride: AudioService.micMuted ? Theme.color.onError : Theme.color.onSecondaryContainer
                onClicked: AudioService.toggleMicMute()
            }

            ExpressiveSlider {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                value: AudioService.micMuted ? 0.0 : AudioService.micVolume
                onMoved: newVal => AudioService.setMicVolume(newVal)
            }

            Text {
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: 38
                horizontalAlignment: Text.AlignRight
                text: AudioService.micMuted ? "Mute" : (Math.round(AudioService.micVolume * 100) + "%")
                color: AudioService.micMuted ? Theme.color.error : Theme.color.onSurfaceVariant
                font.family: Theme.typography.labelMedium.family
                font.pixelSize: Theme.typography.labelMedium.size
                font.features: Theme.typography.tabularNums
            }
        }

        // Output Devices
        Text {
            Layout.leftMargin: Theme.spacing.xs
            Layout.topMargin: Theme.spacing.xxs
            text: "Output Device"
            color: Theme.color.onSurfaceVariant
            font.family: Theme.typography.labelMedium.family
            font.pixelSize: Theme.typography.labelMedium.size
            font.weight: Font.DemiBold
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.xs

            Repeater {
                model: Pipewire.nodes

                delegate: ExpressiveSurface {
                    id: audioSinkDelegate
                    required property PwNode modelData

                    PwObjectTracker {
                        objects: audioSinkDelegate.modelData ? [audioSinkDelegate.modelData] : []
                    }

                    readonly property bool isOutputSink: modelData && modelData.isSink && !modelData.isStream && modelData.audio !== null
                    readonly property bool isDefault: AudioService.sink === modelData

                    visible: isOutputSink
                    Layout.fillWidth: true
                    implicitHeight: isOutputSink ? 36 : 0
                    interactive: true
                    active: isDefault
                    baseRadius: Theme.shape.medium
                    activeRadius: Theme.shape.medium
                    surfaceColor: isDefault ? Theme.color.secondaryContainer : "transparent"
                    stateColor: isDefault ? Theme.color.onSecondaryContainer : Theme.color.onSurface

                    onClicked: Pipewire.preferredDefaultAudioSink = audioSinkDelegate.modelData

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacing.sm
                        anchors.rightMargin: Theme.spacing.sm
                        spacing: Theme.spacing.sm

                        MaterialSymbol {
                            icon: "volume_up"
                            iconSize: 16
                            fill: audioSinkDelegate.isDefault ? 1.0 : 0.0
                            color: audioSinkDelegate.isDefault ? Theme.color.onSecondaryContainer : Theme.color.onSurfaceVariant
                        }

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: audioSinkDelegate.modelData ? (audioSinkDelegate.modelData.description || audioSinkDelegate.modelData.name) : ""
                            color: audioSinkDelegate.isDefault ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                            font.family: Theme.typography.labelLarge.family
                            font.pixelSize: Theme.typography.labelLarge.size
                            font.weight: audioSinkDelegate.isDefault ? Font.Bold : Font.Medium
                        }

                        MaterialSymbol {
                            visible: audioSinkDelegate.isDefault
                            icon: "check"
                            iconSize: 16
                            color: Theme.color.onSecondaryContainer
                        }
                    }
                }
            }
        }

        // Input Devices
        Text {
            visible: AudioService.source !== null
            Layout.leftMargin: Theme.spacing.xs
            Layout.topMargin: Theme.spacing.xxs
            text: "Input Device"
            color: Theme.color.onSurfaceVariant
            font.family: Theme.typography.labelMedium.family
            font.pixelSize: Theme.typography.labelMedium.size
            font.weight: Font.DemiBold
        }

        ColumnLayout {
            visible: AudioService.source !== null
            Layout.fillWidth: true
            spacing: Theme.spacing.xs

            Repeater {
                model: Pipewire.nodes

                delegate: ExpressiveSurface {
                    id: audioSourceDelegate
                    required property PwNode modelData

                    PwObjectTracker {
                        objects: audioSourceDelegate.modelData ? [audioSourceDelegate.modelData] : []
                    }

                    readonly property bool isInputSource: modelData && !modelData.isSink && !modelData.isStream && modelData.audio !== null
                    readonly property bool isDefault: AudioService.source === modelData

                    visible: isInputSource
                    Layout.fillWidth: true
                    implicitHeight: isInputSource ? 36 : 0
                    interactive: true
                    active: isDefault
                    baseRadius: Theme.shape.medium
                    activeRadius: Theme.shape.medium
                    surfaceColor: isDefault ? Theme.color.secondaryContainer : "transparent"
                    stateColor: isDefault ? Theme.color.onSecondaryContainer : Theme.color.onSurface

                    onClicked: Pipewire.preferredDefaultAudioSource = audioSourceDelegate.modelData

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacing.sm
                        anchors.rightMargin: Theme.spacing.sm
                        spacing: Theme.spacing.sm

                        MaterialSymbol {
                            icon: "mic"
                            iconSize: 16
                            fill: audioSourceDelegate.isDefault ? 1.0 : 0.0
                            color: audioSourceDelegate.isDefault ? Theme.color.onSecondaryContainer : Theme.color.onSurfaceVariant
                        }

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: audioSourceDelegate.modelData ? (audioSourceDelegate.modelData.description || audioSourceDelegate.modelData.name) : ""
                            color: audioSourceDelegate.isDefault ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                            font.family: Theme.typography.labelLarge.family
                            font.pixelSize: Theme.typography.labelLarge.size
                            font.weight: audioSourceDelegate.isDefault ? Font.Bold : Font.Medium
                        }

                        MaterialSymbol {
                            visible: audioSourceDelegate.isDefault
                            icon: "check"
                            iconSize: 16
                            color: Theme.color.onSecondaryContainer
                        }
                    }
                }
            }
        }

        // Per-Application Volume Mixer
        ColumnLayout {
            id: appStreamsSection
            Layout.fillWidth: true
            spacing: Theme.spacing.xs
            visible: {
                let count = 0;
                for (let i = 0; i < appStreamRepeater.count; ++i) {
                    const it = appStreamRepeater.itemAt(i);
                    if (it && it.visible)
                        count++;
                }
                return count > 0;
            }

            Text {
                Layout.leftMargin: Theme.spacing.xs
                Layout.topMargin: Theme.spacing.xxs
                text: "Applications"
                color: Theme.color.onSurfaceVariant
                font.family: Theme.typography.labelMedium.family
                font.pixelSize: Theme.typography.labelMedium.size
                font.weight: Font.DemiBold
            }

            Repeater {
                id: appStreamRepeater
                model: Pipewire.nodes

                delegate: ExpressiveSurface {
                    id: streamDelegate
                    required property PwNode modelData

                    PwObjectTracker {
                        objects: streamDelegate.modelData ? [streamDelegate.modelData] : []
                    }

                    readonly property bool isAppStream: modelData && modelData.isStream && modelData.audio !== null
                    readonly property string appLabel: {
                        if (!modelData)
                            return "";
                        if (modelData.properties && modelData.properties["application.name"])
                            return modelData.properties["application.name"];
                        return modelData.description || modelData.name || "App";
                    }
                    readonly property real streamVol: (modelData && modelData.audio)
                        ? Math.max(0.0, Math.min(1.0, modelData.audio.volume))
                        : 0.0
                    readonly property bool streamMuted: (modelData && modelData.audio) ? modelData.audio.muted : false

                    visible: isAppStream
                    Layout.fillWidth: true
                    implicitHeight: isAppStream ? 54 : 0
                    baseRadius: Theme.shape.large
                    surfaceColor: Theme.color.surfaceContainerLow

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacing.sm
                        anchors.rightMargin: Theme.spacing.sm
                        anchors.topMargin: Theme.spacing.xs
                        anchors.bottomMargin: Theme.spacing.xs
                        spacing: 2

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.spacing.xs

                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: streamDelegate.appLabel
                                color: Theme.color.onSurface
                                font.family: Theme.typography.labelMedium.family
                                font.pixelSize: Theme.typography.labelMedium.size
                                font.weight: Font.DemiBold
                            }

                            Text {
                                text: streamDelegate.streamMuted ? "Mute" : (Math.round(streamDelegate.streamVol * 100) + "%")
                                color: streamDelegate.streamMuted ? Theme.color.error : Theme.color.onSurfaceVariant
                                font.family: Theme.typography.labelSmall.family
                                font.pixelSize: Theme.typography.labelSmall.size
                                font.features: Theme.typography.tabularNums
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.spacing.xs

                            ExpressiveIconButton {
                                size: 24
                                iconSize: 14
                                sizeSpec: "xs"
                                variant: streamDelegate.streamMuted ? "filled" : "standard"
                                active: streamDelegate.streamMuted
                                icon: streamDelegate.streamMuted ? "volume_off" : "volume_up"
                                containerColorOverride: streamDelegate.streamMuted ? Theme.color.error : "transparent"
                                contentColorOverride: streamDelegate.streamMuted ? Theme.color.onError : Theme.color.onSurfaceVariant
                                onClicked: {
                                    if (streamDelegate.modelData && streamDelegate.modelData.audio)
                                        streamDelegate.modelData.audio.muted = !streamDelegate.modelData.audio.muted;
                                }
                            }

                            ExpressiveSlider {
                                Layout.fillWidth: true
                                trackHeight: 6
                                handleHeight: 18
                                value: streamDelegate.streamMuted ? 0.0 : streamDelegate.streamVol
                                onMoved: newVal => {
                                    if (streamDelegate.modelData && streamDelegate.modelData.audio) {
                                        if (streamDelegate.modelData.audio.muted && newVal > 0)
                                            streamDelegate.modelData.audio.muted = false;
                                        streamDelegate.modelData.audio.volume = Math.max(0.0, Math.min(1.0, newVal));
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
