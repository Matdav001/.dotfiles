import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../../common"
import "../../../common/components"
import "../../../services"

Item {
    id: root

    property bool isOpen: false
    readonly property int popupWidth: 310
    readonly property string anchorSection: ConfigService.moduleSection("status") || "right"
    readonly property real anchorX: ShellState.barMenuAnchorX

    implicitHeight: toolsCol.implicitHeight + Theme.spacing.md * 2

    function runTool(cmd) {
        ShellState.closeAllPopups();
        Quickshell.execDetached(["sh", "-c", cmd]);
    }

    function _runScreenshot(mode) {
        const dirInit = "dir=\"${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots\"; mkdir -p \"$dir\"; f=\"$dir/screenshot-$(date +%Y%m%d-%H%M%S).png\"";
        switch (mode) {
        case "region":
            root.runTool("pkill -x slurp 2>/dev/null || true; sleep 0.35; " + dirInit + "; g=$(slurp) && grim -g \"$g\" \"$f\" && wl-copy --type image/png < \"$f\"");
            break;
        case "annotate":
            root.runTool("pkill -x slurp 2>/dev/null || true; sleep 0.35; g=$(slurp) && grim -g \"$g\" - | swappy -f -");
            break;
        case "full":
            root.runTool("sleep 0.35; " + dirInit + "; grim \"$f\" && wl-copy --type image/png < \"$f\"");
            break;
        case "delay":
            root.runTool("sleep 3; " + dirInit + "; grim \"$f\" && wl-copy --type image/png < \"$f\"");
            break;
        }
    }

    ColumnLayout {
        id: toolsCol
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
                icon: "build"
                iconSize: 18
                fill: 1.0
                color: Theme.color.primary
            }

            Text {
                Layout.fillWidth: true
                text: "Capture & Tools"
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

        // Capture action grid
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            rowSpacing: Theme.spacing.sm
            columnSpacing: Theme.spacing.sm

            Repeater {
                model: [
                    { mode: "region",   label: "Region",      sub: "Copy & save",    icon: "crop"       },
                    { mode: "annotate", label: "Annotate",    sub: "Open in Swappy", icon: "edit"       },
                    { mode: "full",     label: "Full Screen", sub: "Copy & save",    icon: "screenshot" },
                    { mode: "delay",    label: "3s Delay",    sub: "Timed capture",  icon: "timer"      }
                ]

                delegate: ExpressiveSurface {
                    id: toolTile
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 62
                    interactive: true
                    baseRadius: Theme.shape.large
                    pressedRadius: Theme.shape.small
                    surfaceColor: Theme.color.surfaceContainerLow
                    onClicked: root._runScreenshot(toolTile.modelData.mode)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacing.sm
                        anchors.rightMargin: Theme.spacing.sm
                        spacing: Theme.spacing.sm

                        Rectangle {
                            implicitWidth: 34
                            implicitHeight: 34
                            radius: Theme.shape.full
                            color: Theme.color.primaryContainer

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: toolTile.modelData.icon
                                iconSize: 17
                                color: Theme.color.onPrimaryContainer
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: toolTile.modelData.label
                                color: Theme.color.onSurface
                                font.family: Theme.typography.labelLarge.family
                                font.pixelSize: Theme.typography.labelLarge.size
                                font.weight: Font.DemiBold
                            }

                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: toolTile.modelData.sub
                                color: Theme.color.onSurfaceVariant
                                font.family: Theme.typography.labelSmall.family
                                font.pixelSize: Theme.typography.labelSmall.size
                            }
                        }
                    }
                }
            }
        }

        // Color Picker
        ExpressiveSurface {
            Layout.fillWidth: true
            implicitHeight: 44
            interactive: true
            baseRadius: Theme.shape.large
            pressedRadius: Theme.shape.small
            surfaceColor: Theme.color.surfaceContainerLow
            onClicked: root.runTool("sleep 0.35; hyprpicker -a")

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacing.md
                anchors.rightMargin: Theme.spacing.md
                spacing: Theme.spacing.sm

                MaterialSymbol {
                    icon: "colorize"
                    iconSize: 18
                    color: Theme.color.secondary
                }

                Text {
                    Layout.fillWidth: true
                    text: "Color Picker"
                    color: Theme.color.onSurface
                    font.family: Theme.typography.labelLarge.family
                    font.pixelSize: Theme.typography.labelLarge.size
                    font.weight: Font.Medium
                }

                Text {
                    text: "Copy Hex"
                    color: Theme.color.onSurfaceVariant
                    font.family: Theme.typography.labelSmall.family
                    font.pixelSize: Theme.typography.labelSmall.size
                }
            }
        }

        // Keep Awake quick toggle
        ExpressiveSurface {
            Layout.fillWidth: true
            implicitHeight: 44
            interactive: true
            active: SystemActionsService.keepAwakeEnabled
            baseRadius: Theme.shape.large
            activeRadius: Theme.shape.medium
            surfaceColor: SystemActionsService.keepAwakeEnabled ? Theme.color.tertiaryContainer : Theme.color.surfaceContainerLow
            stateColor: SystemActionsService.keepAwakeEnabled ? Theme.color.onTertiaryContainer : Theme.color.onSurface
            onClicked: SystemActionsService.toggleKeepAwake()

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacing.md
                anchors.rightMargin: Theme.spacing.md
                spacing: Theme.spacing.sm

                MaterialSymbol {
                    icon: "coffee"
                    iconSize: 18
                    fill: SystemActionsService.keepAwakeEnabled ? 1.0 : 0.0
                    color: SystemActionsService.keepAwakeEnabled ? Theme.color.onTertiaryContainer : Theme.color.onSurfaceVariant
                }

                Text {
                    Layout.fillWidth: true
                    text: "Keep Awake"
                    color: SystemActionsService.keepAwakeEnabled ? Theme.color.onTertiaryContainer : Theme.color.onSurface
                    font.family: Theme.typography.labelLarge.family
                    font.pixelSize: Theme.typography.labelLarge.size
                    font.weight: SystemActionsService.keepAwakeEnabled ? Font.Bold : Font.Medium
                }

                Text {
                    text: SystemActionsService.keepAwakeEnabled ? "Active" : "Off"
                    color: SystemActionsService.keepAwakeEnabled ? Theme.color.onTertiaryContainer : Theme.color.onSurfaceVariant
                    font.family: Theme.typography.labelSmall.family
                    font.pixelSize: Theme.typography.labelSmall.size
                }
            }
        }
    }
}
