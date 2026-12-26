import QtQuick
import QtQuick.Layouts
import "../.."
import ".."

ExpressiveSurface {
    id: fieldRoot

    property alias text: fieldInput.text
    property string placeholder: ""
    property bool password: false
    readonly property bool inputActiveFocus: fieldInput.activeFocus

    signal accepted()
    signal editingFinished()
    signal escapePressed()

    function forceInputFocus() {
        fieldInput.forceActiveFocus();
    }

    Layout.fillWidth: true
    implicitHeight: 40
    baseRadius: Theme.shape.medium
    surfaceColor: Theme.color.surfaceContainerHigh
    outlineColor: fieldInput.activeFocus ? Theme.color.primary : Theme.withAlpha(Theme.color.outlineVariant, 0.55)
    outlineWidth: fieldInput.activeFocus ? 2 : 1

    TextInput {
        id: fieldInput
        anchors.fill: parent
        anchors.leftMargin: Theme.spacing.md
        anchors.rightMargin: Theme.spacing.md
        verticalAlignment: TextInput.AlignVCenter
        echoMode: fieldRoot.password ? TextInput.Password : TextInput.Normal
        color: Theme.color.onSurface
        selectionColor: Theme.color.primaryContainer
        selectedTextColor: Theme.color.onPrimaryContainer
        font.family: Theme.typography.bodyMedium.family
        font.pixelSize: Theme.typography.bodyMedium.size
        clip: true

        onAccepted: fieldRoot.accepted()
        onEditingFinished: fieldRoot.editingFinished()
        Keys.onEscapePressed: event => {
            fieldRoot.escapePressed();
            event.accepted = true;
        }

        Text {
            anchors.fill: parent
            verticalAlignment: Text.AlignVCenter
            visible: !fieldInput.text && !fieldInput.activeFocus
            text: fieldRoot.placeholder
            color: Theme.color.onSurfaceVariant
            font: fieldInput.font
            elide: Text.ElideRight
        }
    }
}
