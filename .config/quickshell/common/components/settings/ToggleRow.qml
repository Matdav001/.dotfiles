import QtQuick
import QtQuick.Layouts
import "../.."
import ".."

RowLayout {
    id: toggleRow

    property string title: ""
    property string subtitle: ""
    property string settingKey: ""
    property bool checkedValue: false
    property bool controlEnabled: true
    signal switchToggled(bool newState)

    Layout.fillWidth: true
    spacing: Theme.spacing.md

    ColumnLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.alignment: Qt.AlignVCenter
        spacing: 2

        Text {
            Layout.fillWidth: true
            text: toggleRow.title
            color: Theme.color.onSurface
            font.family: Theme.typography.bodyMedium.family
            font.pixelSize: Theme.typography.bodyMedium.size
            font.weight: Font.Medium
            elide: Text.ElideRight
        }

        Text {
            Layout.fillWidth: true
            visible: toggleRow.subtitle !== ""
            text: toggleRow.subtitle
            wrapMode: Text.Wrap
            color: Theme.color.onSurfaceVariant
            font.family: Theme.typography.bodySmall.family
            font.pixelSize: Theme.typography.bodySmall.size
        }
    }

    ExpressiveSwitch {
        Layout.alignment: Qt.AlignVCenter
        enabled: toggleRow.controlEnabled
        checked: toggleRow.checkedValue
        onToggled: newState => {
            if (toggleRow.settingKey !== "")
                ConfigService.setSetting(toggleRow.settingKey, newState);
            toggleRow.switchToggled(newState);
        }
    }
}
