import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import "../../../common"
import "../../../common/components"
import "../../../services"

Item {
    id: root

    property bool isOpen: false
    readonly property int popupWidth: 340
    readonly property string anchorSection: ConfigService.moduleSection("status") || "right"
    readonly property real anchorX: ShellState.barMenuAnchorX

    implicitHeight: audioMenuCol.implicitHeight + Theme.spacing.md * 2

    // Single tracker for all PipeWire nodes (avoids 3x redundant Repeater/Tracker overhead)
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

    component AudioDeviceRow: ExpressiveSurface {
        id: devRow
        required property PwNode node
        required property bool isDefault
        required property string deviceIcon
        signal selected(PwNode targetNode)

        Layout.fillWidth: true
        implicitHeight: 36
        interactive: true
        active: devRow.isDefault
        baseRadius: Theme.shape.medium
        activeRadius: Theme.shape.medium
        surfaceColor: devRow.isDefault ? Theme.color.secondaryContainer : "transparent"
        stateColor: devRow.isDefault ? Theme.color.onSecondaryContainer : Theme.color.onSurface

        onClicked: devRow.selected(devRow.node)

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.spacing.sm
            anchors.rightMargin: Theme.spacing.sm
            spacing: Theme.spacing.sm

            MaterialSymbol {
                icon: devRow.deviceIcon
                iconSize: 16
                fill: devRow.isDefault ? 1.0 : 0.0
                color: devRow.isDefault ? Theme.color.onSecondaryContainer : Theme.color.onSurfaceVariant
            }

            Text {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: devRow.node ? (devRow.node.description || devRow.node.name) : ""
                color: devRow.isDefault ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                font.family: Theme.typography.labelLarge.family
                font.pixelSize: Theme.typography.labelLarge.size
                font.weight: devRow.isDefault ? Font.Bold : Font.Medium
            }

            MaterialSymbol {
                visible: devRow.isDefault
                icon: "check"
                iconSize: 16
                color: Theme.color.onSecondaryContainer
            }
        }
    }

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
                disabled: !AudioService.ready
                icon: AudioService.volumeIcon
                containerColorOverride: AudioService.muted ? Theme.color.error : "transparent"
                contentColorOverride: AudioService.muted ? Theme.color.onError : "transparent"
                onClicked: AudioService.toggleMute(false)
            }

            ExpressiveSlider {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                enabled: AudioService.ready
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
                contentColorOverride: AudioService.micMuted ? Theme.color.onError : "transparent"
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
            visible: root.outputSinks.length > 0
            Layout.leftMargin: Theme.spacing.xs
            Layout.topMargin: Theme.spacing.xxs
            text: "Output Device"
            color: Theme.color.onSurfaceVariant
            font.family: Theme.typography.labelMedium.family
            font.pixelSize: Theme.typography.labelMedium.size
            font.weight: Font.DemiBold
        }

        ColumnLayout {
            visible: root.outputSinks.length > 0
            Layout.fillWidth: true
            spacing: Theme.spacing.xs

            Repeater {
                model: root.outputSinks

                delegate: AudioDeviceRow {
                    required property PwNode modelData
                    node: modelData
                    isDefault: AudioService.sink === modelData
                    deviceIcon: "volume_up"
                    onSelected: targetNode => {
                        Pipewire.preferredDefaultAudioSink = targetNode;
                    }
                }
            }
        }

        // Input Devices
        Text {
            visible: root.inputSources.length > 0
            Layout.leftMargin: Theme.spacing.xs
            Layout.topMargin: Theme.spacing.xxs
            text: "Input Device"
            color: Theme.color.onSurfaceVariant
            font.family: Theme.typography.labelMedium.family
            font.pixelSize: Theme.typography.labelMedium.size
            font.weight: Font.DemiBold
        }

        ColumnLayout {
            visible: root.inputSources.length > 0
            Layout.fillWidth: true
            spacing: Theme.spacing.xs

            Repeater {
                model: root.inputSources

                delegate: AudioDeviceRow {
                    required property PwNode modelData
                    node: modelData
                    isDefault: AudioService.source === modelData
                    deviceIcon: "mic"
                    onSelected: targetNode => {
                        Pipewire.preferredDefaultAudioSource = targetNode;
                    }
                }
            }
        }

        // Per-Application Volume Mixer
        ColumnLayout {
            id: appStreamsSection
            Layout.fillWidth: true
            spacing: Theme.spacing.xs
            visible: root.appStreams.length > 0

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
                model: root.appStreams

                delegate: ExpressiveSurface {
                    id: streamDelegate
                    required property PwNode modelData

                    readonly property string appLabel: {
                        if (!streamDelegate.modelData)
                            return "";
                        if (streamDelegate.modelData.properties && streamDelegate.modelData.properties["application.name"])
                            return streamDelegate.modelData.properties["application.name"];
                        return streamDelegate.modelData.description || streamDelegate.modelData.name || "App";
                    }
                    readonly property real streamVol: {
                        const v = (streamDelegate.modelData && streamDelegate.modelData.audio)
                            ? streamDelegate.modelData.audio.volume
                            : 0.0;
                        return Number.isFinite(v) ? Math.max(0.0, Math.min(1.0, v)) : 0.0;
                    }
                    readonly property bool streamMuted: (streamDelegate.modelData && streamDelegate.modelData.audio)
                        ? streamDelegate.modelData.audio.muted
                        : false

                    Layout.fillWidth: true
                    implicitHeight: 54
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
                                contentColorOverride: streamDelegate.streamMuted ? Theme.color.onError : "transparent"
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
                                    if (streamDelegate.modelData && streamDelegate.modelData.audio && Number.isFinite(newVal)) {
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
