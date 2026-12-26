import QtQuick
import QtQuick.Layouts
import "../../../common"
import "../../../common/components"

Rectangle {
    id: root

    property string placeholderText: "Filter..."
    property alias text: input.text

    signal accepted()
    signal moveUp()
    signal moveDown()

    function forceInputFocus() {
        input.forceActiveFocus();
    }

    function clear() {
        input.text = "";
    }

    Layout.fillWidth: true
    implicitHeight: 34
    radius: Theme.shape.full
    color: Theme.color.surfaceContainerLow
    border.width: input.activeFocus ? 2 : 1
    border.color: input.activeFocus ? Theme.color.primary : Theme.withAlpha(Theme.color.outlineVariant, 0.45)

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.spacing.sm
        anchors.rightMargin: Theme.spacing.xs
        spacing: Theme.spacing.xs

        MaterialSymbol {
            icon: "search"
            iconSize: 15
            color: Theme.color.onSurfaceVariant
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text.length === 0
                text: root.placeholderText
                color: Theme.withAlpha(Theme.color.onSurfaceVariant, 0.65)
                font.family: Theme.typography.bodySmall.family
                font.pixelSize: Theme.typography.bodySmall.size
            }

            TextInput {
                id: input
                anchors.fill: parent
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.color.onSurface
                selectionColor: Theme.color.primaryContainer
                selectedTextColor: Theme.color.onPrimaryContainer
                font.family: Theme.typography.bodySmall.family
                font.pixelSize: Theme.typography.bodySmall.size
                clip: true

                onAccepted: root.accepted()
                Keys.onUpPressed: event => {
                    root.moveUp();
                    event.accepted = true;
                }
                Keys.onDownPressed: event => {
                    root.moveDown();
                    event.accepted = true;
                }
            }
        }

        ExpressiveIconButton {
            visible: input.text.length > 0
            size: 24
            iconSize: 14
            sizeSpec: "xs"
            variant: "standard"
            icon: "close"
            onClicked: {
                input.text = "";
                input.forceActiveFocus();
            }
        }
    }
}
