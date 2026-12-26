import QtQuick
import QtQuick.Layouts
import "../.."

// Static M3 card container (avoids ExpressiveSurface corner-morph on initial tab show)
Rectangle {
    id: card

    default property alias content: cardColumn.data
    property string title: ""

    Layout.fillWidth: true
    Layout.alignment: Qt.AlignTop
    implicitHeight: cardColumn.implicitHeight + Theme.spacing.lg * 2
    radius: Theme.shape.large
    color: Theme.color.surfaceContainerLow
    border.color: Theme.withAlpha(Theme.color.outlineVariant, 0.45)
    border.width: 1

    ColumnLayout {
        id: cardColumn
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.spacing.lg
        spacing: Theme.spacing.md

        Text {
            Layout.fillWidth: true
            visible: card.title !== ""
            text: card.title
            color: Theme.color.primary
            font.family: Theme.typography.labelLarge.family
            font.pixelSize: Theme.typography.labelLarge.size
            font.weight: Font.Bold
        }
    }
}
