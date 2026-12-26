import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../../common"
import "../../../common/components"
import "../../../services"

Item {
    id: root

    property bool isOpen: false
    readonly property int popupWidth: 340
    readonly property string anchorSection: ConfigService.moduleSection("status") || "right"
    readonly property real anchorX: ShellState.barMenuAnchorX

    implicitHeight: sysinfoCol.implicitHeight + Theme.spacing.md * 2

    component MetricCard: ExpressiveSurface {
        id: card
        required property string icon
        required property string label
        required property color accentColor
        required property string valueText
        required property var historyValues
        property string detailText: ""
        property string tempText: ""
        property bool tempHot: false

        Layout.fillWidth: true
        implicitHeight: cardCol.implicitHeight + Theme.spacing.sm * 2
        baseRadius: Theme.shape.large
        surfaceColor: Theme.color.surfaceContainerLow

        ColumnLayout {
            id: cardCol
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: Theme.spacing.sm
            spacing: Theme.spacing.xs + 2

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.xs

                MaterialSymbol {
                    icon: card.icon
                    iconSize: 16
                    color: card.accentColor
                }

                Text {
                    Layout.fillWidth: true
                    text: card.label
                    color: Theme.color.onSurface
                    font.family: Theme.typography.labelLarge.family
                    font.pixelSize: Theme.typography.labelLarge.size
                    font.weight: Font.DemiBold
                }

                Text {
                    visible: card.detailText !== ""
                    text: card.detailText
                    color: Theme.color.onSurfaceVariant
                    font.family: Theme.typography.labelMedium.family
                    font.pixelSize: Theme.typography.labelMedium.size
                    font.features: Theme.typography.tabularNums
                }

                Text {
                    visible: card.tempText !== ""
                    text: card.tempText
                    color: card.tempHot ? Theme.color.error : Theme.color.onSurfaceVariant
                    font.family: Theme.typography.labelMedium.family
                    font.pixelSize: Theme.typography.labelMedium.size
                    font.features: Theme.typography.tabularNums
                }

                Text {
                    text: card.valueText
                    color: card.accentColor
                    font.family: Theme.typography.labelLarge.family
                    font.pixelSize: Theme.typography.labelLarge.size
                    font.weight: Font.Bold
                    font.features: Theme.typography.tabularNums
                }
            }

            SparklineGraph {
                Layout.fillWidth: true
                implicitHeight: 48
                values: card.historyValues
                lineColor: card.accentColor
                maxPoints: SystemMonitorService.historyLength
            }
        }
    }

    ColumnLayout {
        id: sysinfoCol
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.spacing.md
        spacing: Theme.spacing.sm

        // Header
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.spacing.xs
            spacing: Theme.spacing.sm

            MaterialSymbol {
                icon: "monitoring"
                iconSize: 18
                fill: 1.0
                color: Theme.color.primary
            }

            Text {
                Layout.fillWidth: true
                text: "System Monitor"
                color: Theme.color.onSurface
                font.family: Theme.typography.titleSmall.family
                font.pixelSize: Theme.typography.titleSmall.size
                font.weight: Font.Bold
            }

            Rectangle {
                visible: SystemMonitorService.uptimeText !== ""
                implicitHeight: 22
                implicitWidth: uptimeLabel.implicitWidth + 14
                radius: Theme.shape.full
                color: Theme.color.surfaceContainerHigh

                Text {
                    id: uptimeLabel
                    anchors.centerIn: parent
                    text: "Up " + SystemMonitorService.uptimeText
                    color: Theme.color.onSurfaceVariant
                    font.family: Theme.typography.labelSmall.family
                    font.pixelSize: Theme.typography.labelSmall.size
                    font.features: Theme.typography.tabularNums
                }
            }

            ExpressiveIconButton {
                size: 28
                iconSize: 16
                sizeSpec: "xs"
                variant: "standard"
                icon: "terminal"
                onClicked: {
                    ShellState.closeAllPopups();
                    Quickshell.execDetached(["kitty", "-e", "btop"]);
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

        // CPU
        MetricCard {
            icon: "developer_board"
            label: "CPU"
            accentColor: Theme.color.primary
            tempText: SystemMonitorService.cpuTempC >= 0 ? (Math.round(SystemMonitorService.cpuTempC) + "°C") : ""
            tempHot: SystemMonitorService.cpuTempC >= 80
            valueText: SystemMonitorService.cpuPercent + "%"
            historyValues: SystemMonitorService.cpuHistory
        }

        // Memory
        MetricCard {
            icon: "memory"
            label: "Memory"
            accentColor: Theme.color.secondary
            detailText: SystemMonitorService.memUsedGb.toFixed(1) + " / " + SystemMonitorService.memTotalGb.toFixed(1) + " GB"
            valueText: SystemMonitorService.memPercent + "%"
            historyValues: SystemMonitorService.memHistory
        }

        // GPU (when available)
        MetricCard {
            visible: SystemMonitorService.gpuPercent >= 0
            icon: "widgets"
            label: "GPU"
            accentColor: Theme.color.tertiary
            detailText: SystemMonitorService.vramTotalGb > 0
                ? (SystemMonitorService.vramUsedGb.toFixed(1) + " / " + SystemMonitorService.vramTotalGb.toFixed(1) + " GB")
                : ""
            tempText: SystemMonitorService.gpuTempC >= 0 ? (Math.round(SystemMonitorService.gpuTempC) + "°C") : ""
            tempHot: SystemMonitorService.gpuTempC >= 80
            valueText: SystemMonitorService.gpuPercent + "%"
            historyValues: SystemMonitorService.gpuHistory
        }

        // Storage & NVMe Temp footer
        ExpressiveSurface {
            Layout.fillWidth: true
            implicitHeight: 40
            baseRadius: Theme.shape.large
            surfaceColor: Theme.color.surfaceContainerLow

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacing.sm
                anchors.rightMargin: Theme.spacing.sm
                spacing: Theme.spacing.sm

                MaterialSymbol {
                    icon: "storage"
                    iconSize: 16
                    color: Theme.color.onSurfaceVariant
                }

                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    text: "Disk (/)  " + SystemMonitorService.diskUsedGb.toFixed(0) + " / " + SystemMonitorService.diskTotalGb.toFixed(0) + " GB (" + SystemMonitorService.diskPercent + "%)"
                    color: Theme.color.onSurface
                    font.family: Theme.typography.labelMedium.family
                    font.pixelSize: Theme.typography.labelMedium.size
                    font.features: Theme.typography.tabularNums
                }

                RowLayout {
                    visible: SystemMonitorService.nvmeTempC >= 0
                    spacing: Theme.spacing.xxs

                    MaterialSymbol {
                        icon: "thermostat"
                        iconSize: 14
                        color: Theme.color.onSurfaceVariant
                    }

                    Text {
                        text: Math.round(SystemMonitorService.nvmeTempC) + "°C"
                        color: Theme.color.onSurfaceVariant
                        font.family: Theme.typography.labelMedium.family
                        font.pixelSize: Theme.typography.labelMedium.size
                        font.features: Theme.typography.tabularNums
                    }
                }
            }
        }

        // Swap & Load Average strip
        ExpressiveSurface {
            visible: SystemMonitorService.loadAvgText !== "" || SystemMonitorService.swapTotalGb > 0
            Layout.fillWidth: true
            implicitHeight: 34
            baseRadius: Theme.shape.large
            surfaceColor: Theme.color.surfaceContainerLow

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacing.sm
                anchors.rightMargin: Theme.spacing.sm
                spacing: Theme.spacing.sm

                Text {
                    visible: SystemMonitorService.loadAvgText !== ""
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    text: "Load " + SystemMonitorService.loadAvgText
                    color: Theme.color.onSurfaceVariant
                    font.family: Theme.typography.labelSmall.family
                    font.pixelSize: Theme.typography.labelSmall.size
                    font.features: Theme.typography.tabularNums
                }

                Text {
                    visible: SystemMonitorService.swapTotalGb > 0
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    text: "Swap " + SystemMonitorService.swapUsedGb.toFixed(1) + " / " + SystemMonitorService.swapTotalGb.toFixed(1) + " GB"
                    color: Theme.color.onSurfaceVariant
                    font.family: Theme.typography.labelSmall.family
                    font.pixelSize: Theme.typography.labelSmall.size
                    font.features: Theme.typography.tabularNums
                }
            }
        }

        // Top Processes
        ExpressiveSurface {
            visible: SystemMonitorService.topProcesses.length > 0
            Layout.fillWidth: true
            implicitHeight: procCol.implicitHeight + Theme.spacing.sm * 2
            baseRadius: Theme.shape.large
            surfaceColor: Theme.color.surfaceContainerLow

            ColumnLayout {
                id: procCol
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: Theme.spacing.sm
                spacing: Theme.spacing.xxs

                Text {
                    text: "Top Processes"
                    color: Theme.color.onSurfaceVariant
                    font.family: Theme.typography.labelSmall.family
                    font.pixelSize: Theme.typography.labelSmall.size
                    font.weight: Font.Bold
                }

                Repeater {
                    model: SystemMonitorService.topProcesses

                    delegate: RowLayout {
                        id: procRow
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: Theme.spacing.sm

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: procRow.modelData.name
                            color: Theme.color.onSurface
                            font.family: Theme.typography.labelMedium.family
                            font.pixelSize: Theme.typography.labelMedium.size
                        }

                        Text {
                            text: procRow.modelData.cpu.toFixed(1) + "% CPU"
                            color: Theme.color.primary
                            font.family: Theme.typography.labelSmall.family
                            font.pixelSize: Theme.typography.labelSmall.size
                            font.features: Theme.typography.tabularNums
                        }

                        Text {
                            Layout.preferredWidth: 64
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignRight
                            text: procRow.modelData.mem.toFixed(1) + "% RAM"
                            color: Theme.color.onSurfaceVariant
                            font.family: Theme.typography.labelSmall.family
                            font.pixelSize: Theme.typography.labelSmall.size
                            font.features: Theme.typography.tabularNums
                        }
                    }
                }
            }
        }
    }
}
