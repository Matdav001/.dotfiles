import QtQuick
import QtQuick.Layouts
import "../.."

// Cycle-free key/value info row (never references parent.width in Layout.*)
RowLayout {
    id: infoRow

    property string label: ""
    property string valueText: ""

    Layout.fillWidth: true
    spacing: Theme.spacing.md

    Text {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.preferredWidth: 2
        elide: Text.ElideRight
        text: infoRow.label
        color: Theme.color.onSurfaceVariant
        font.family: Theme.typography.bodyMedium.family
        font.pixelSize: Theme.typography.bodyMedium.size
    }

    Text {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.preferredWidth: 3
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideRight
        text: infoRow.valueText
        color: Theme.color.onSurface
        font.family: Theme.typography.labelLarge.family
        font.pixelSize: Theme.typography.labelLarge.size
        font.weight: Font.Medium
    }
}
