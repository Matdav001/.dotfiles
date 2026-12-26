import QtQuick
import QtQuick.Layouts
import "../.."
import ".."

RowLayout {
    id: segRow

    property string title: ""
    property string subtitle: ""
    // [{ value, label, icon? }]
    property var options: []
    property var currentValue: null
    signal optionSelected(var value)

    Layout.fillWidth: true
    spacing: Theme.spacing.sm

    ColumnLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.alignment: Qt.AlignVCenter
        spacing: 2

        Text {
            Layout.fillWidth: true
            text: segRow.title
            color: Theme.color.onSurface
            font.family: Theme.typography.bodyMedium.family
            font.pixelSize: Theme.typography.bodyMedium.size
            font.weight: Font.Medium
            elide: Text.ElideRight
        }

        Text {
            Layout.fillWidth: true
            visible: segRow.subtitle !== ""
            text: segRow.subtitle
            wrapMode: Text.Wrap
            color: Theme.color.onSurfaceVariant
            font.family: Theme.typography.bodySmall.family
            font.pixelSize: Theme.typography.bodySmall.size
        }
    }

    RowLayout {
        Layout.alignment: Qt.AlignVCenter
        spacing: Theme.spacing.xs

        Repeater {
            model: segRow.options

            delegate: ExpressiveButton {
                id: optBtn
                required property var modelData
                readonly property bool isSelected: optBtn.modelData.value === segRow.currentValue

                sizeSpec: "xs"
                icon: optBtn.modelData.icon || ""
                text: optBtn.modelData.label
                variant: optBtn.isSelected ? "filled" : "outlined"
                onClicked: segRow.optionSelected(optBtn.modelData.value)
            }
        }
    }
}
