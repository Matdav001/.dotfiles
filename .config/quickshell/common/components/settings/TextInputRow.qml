import QtQuick
import QtQuick.Layouts
import "../.."

ColumnLayout {
    id: textInputRow

    property string title: ""
    property string subtitle: ""
    property string placeholder: ""
    property string settingKey: ""
    property string currentValue: ""
    property bool _dirty: false

    function _commit() {
        if (!textInputRow._dirty || textInputRow.settingKey === "")
            return;
        textInputRow._dirty = false;
        ConfigService.setSetting(textInputRow.settingKey, field.text.trim());
    }

    Layout.fillWidth: true
    spacing: Theme.spacing.xs

    onCurrentValueChanged: {
        if (!field.inputActiveFocus && field.text !== textInputRow.currentValue) {
            field.text = textInputRow.currentValue;
            textInputRow._dirty = false;
        }
    }

    Component.onCompleted: {
        field.text = textInputRow.currentValue;
        textInputRow._dirty = false;
    }

    Component.onDestruction: textInputRow._commit()

    Text {
        Layout.fillWidth: true
        text: textInputRow.title
        color: Theme.color.onSurface
        font.family: Theme.typography.bodyMedium.family
        font.pixelSize: Theme.typography.bodyMedium.size
        font.weight: Font.Medium
        elide: Text.ElideRight
    }

    Text {
        Layout.fillWidth: true
        visible: textInputRow.subtitle !== ""
        text: textInputRow.subtitle
        wrapMode: Text.Wrap
        color: Theme.color.onSurfaceVariant
        font.family: Theme.typography.bodySmall.family
        font.pixelSize: Theme.typography.bodySmall.size
    }

    StyledTextField {
        id: field
        placeholder: textInputRow.placeholder
        onTextChanged: {
            if (field.text !== textInputRow.currentValue)
                textInputRow._dirty = true;
        }
        onEditingFinished: textInputRow._commit()
        onAccepted: textInputRow._commit()
    }
}
