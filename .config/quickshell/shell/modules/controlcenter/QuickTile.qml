import QtQuick
import QtQuick.Layouts
import "../../common"
import "../../common/components"

ExpressiveSurface {
    id: root

    property string icon: "wifi"
    property string title: "Title"
    property string subtitle: "Status"

    interactive: true
    Accessible.role: Accessible.Button
    Accessible.name: root.subtitle ? (root.title + ", " + root.subtitle) : root.title
    implicitHeight: 64
    Layout.fillWidth: true

    // M (56-64dp) spec from Theme.components.button.m
    baseRadius: Theme.shape.full
    activeRadius: Theme.components.button.m.squareRadius
    pressedRadius: Theme.components.button.m.pressedRadius

    surfaceColor: root.active ? Theme.color.primary : Theme.color.surfaceContainerHigh
    stateColor: root.active ? Theme.color.onPrimary : Theme.color.onSurface
    outlineColor: root.active ? "transparent" : Theme.withAlpha(Theme.color.outlineVariant, 0.4)
    outlineWidth: root.active ? 0 : 1

    readonly property color fgPrimary: root.active ? Theme.color.onPrimary : Theme.color.onSurface
    readonly property color fgSecondary: root.active
        ? Theme.withAlpha(Theme.color.onPrimary, 0.82)
        : Theme.color.onSurfaceVariant

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.spacing.md
        anchors.rightMargin: Theme.spacing.md
        spacing: Theme.spacing.sm

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 36
            implicitHeight: 36
            property real _targetRadius: root.active ? Theme.components.button.s.squareRadius : height / 2
            Behavior on _targetRadius {
                enabled: root.layoutReady && Theme.motion.enabled
                SpatialSpring { speed: "fast" }
            }
            radius: Math.max(0, Math.min(height / 2, _targetRadius))
            color: root.active ? Theme.color.primaryContainer : Theme.color.surfaceContainerHighest

            MaterialSymbol {
                anchors.centerIn: parent
                icon: root.icon
                iconSize: 20
                fill: root.active ? 1.0 : 0.0
                weight: root.active ? 600 : 400
                color: root.active ? Theme.color.onPrimaryContainer : Theme.color.onSurfaceVariant
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 1

            Text {
                Layout.fillWidth: true
                text: root.title
                elide: Text.ElideRight
                color: root.fgPrimary
                font.family: Theme.typography.labelLarge.family
                font.pixelSize: Theme.typography.labelLarge.size
                font.weight: Font.DemiBold
            }

            Text {
                Layout.fillWidth: true
                text: root.subtitle
                elide: Text.ElideRight
                color: root.fgSecondary
                font.family: Theme.typography.labelSmall.family
                font.pixelSize: Theme.typography.labelSmall.size
            }
        }
    }
}
