import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../common"
import "../../common/components"
import "../../services"

PanelWindow {
    id: root

    WlrLayershell.namespace: "quickshell-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusiveZone: 0

    readonly property bool isBottom: ConfigService.osdPosition === "bottom"
    readonly property bool isTopRight: ConfigService.osdPosition === "top-right"
    readonly property int _edgeMargin: ConfigService.osdMargin
    readonly property int _animPad: 24

    anchors {
        top: !root.isBottom
        bottom: root.isBottom
        right: root.isTopRight
    }
    margins {
        top: 0
        bottom: 0
        right: 0
    }

    property bool _entered: false
    readonly property bool isOpen: root._entered && ShellState.osdVisible
    Component.onCompleted: Qt.callLater(() => { root._entered = true; })

    implicitWidth: root.isTopRight ? (osdCard.width + root._edgeMargin + 16) : (osdCard.width + 32)
    implicitHeight: root._edgeMargin + osdCard.height + root._animPad + 16
    color: "transparent"

    mask: Region {
        item: ShellState.osdVisible ? osdCard : null
    }

    ExpressiveSurface {
        id: osdCard
        x: 16
        width: 288
        height: 54
        visible: opacity > 0.01

        readonly property real _openY: root.isBottom ? (root._animPad + 8) : (root._edgeMargin + 8)
        readonly property real _closedY: root.isBottom
            ? (root._animPad + 8 + Math.min(18, root._edgeMargin))
            : Math.max(8, root._edgeMargin - 8)

        y: root.isOpen ? _openY : _closedY
        opacity: root.isOpen ? 1.0 : 0.0
        scale: root.isOpen ? 1.0 : 0.90

        baseRadius: Theme.shape.full
        surfaceColor: Theme.color.surfaceContainerHigh
        outlineColor: Theme.withAlpha(Theme.color.outlineVariant, 0.55)
        outlineWidth: 1

        Behavior on y {
            enabled: Theme.motion.enabled
            SpatialSpring { speed: "default" }
        }

        Behavior on scale {
            enabled: Theme.motion.enabled
            SpatialSpring { speed: "default" }
        }

        Behavior on opacity {
            enabled: Theme.motion.enabled
            EffectsSpring { speed: "fast" }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.spacing.lg
            anchors.rightMargin: Theme.spacing.lg
            spacing: Theme.spacing.md

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 34
                implicitHeight: 34
                radius: Theme.shape.full
                color: ShellState.osdMuted ? Theme.color.errorContainer : Theme.color.primaryContainer

                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: ShellState.osdIcon
                    iconSize: 20
                    fill: 1.0
                    color: ShellState.osdMuted ? Theme.color.onErrorContainer : Theme.color.onPrimaryContainer
                }
            }

            ExpressiveSlider {
                id: osdSlider
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                trackHeight: 14
                value: ShellState.osdMuted ? 0.0 : ShellState.osdValue
                activeTrackColor: ShellState.osdMuted ? Theme.color.error : Theme.color.primary
                thumbColor: ShellState.osdMuted ? Theme.color.error : Theme.color.primary
                onPressedChanged: {
                    if (pressed || hovered)
                        ShellState.pauseOsdTimer();
                    else
                        ShellState.restartOsdTimer();
                }
                onHoveredChanged: {
                    if (pressed || hovered)
                        ShellState.pauseOsdTimer();
                    else
                        ShellState.restartOsdTimer();
                }
                onMoved: newValue => {
                    if (ShellState.osdType === "volume")
                        AudioService.setVolume(newValue, true);
                    else if (ShellState.osdType === "brightness")
                        BrightnessService.setBrightness(newValue, true);
                }
            }

            Text {
                Layout.preferredWidth: 52
                Layout.minimumWidth: 52
                Layout.alignment: Qt.AlignVCenter
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignRight
                verticalAlignment: Text.AlignVCenter
                text: ShellState.osdLabel
                color: Theme.color.onSurface
                font.family: Theme.typography.labelLarge.family
                font.pixelSize: Theme.typography.labelLarge.size
                font.weight: Font.Bold
                font.features: Theme.typography.tabularNums
            }
        }
    }
}
