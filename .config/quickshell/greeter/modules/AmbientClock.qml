import QtQuick
import QtQuick.Layouts
import Quickshell
import "../common"
import "../common/components"

ColumnLayout {
    id: root

    spacing: Theme.spacing.xs

    SystemClock {
        id: sysClock
        precision: SystemClock.Minutes
    }

    // Hero Expressive Display Clock with Tabular Numerals
    Text {
        Layout.alignment: Qt.AlignHCenter
        text: Qt.formatDateTime(sysClock.date, ConfigService.clockUse24Hour ? "HH:mm" : "h:mm ap")
        color: Theme.color.onSurface
        font.family: Theme.typography.displayLarge.family
        font.pixelSize: 88
        font.weight: Font.Bold
        font.letterSpacing: -1.5
        font.features: Theme.typography.tabularNums
    }

    // Expressive Date Pill
    Rectangle {
        Layout.alignment: Qt.AlignHCenter
        implicitHeight: 32
        implicitWidth: dateText.implicitWidth + Theme.spacing.lg * 2
        radius: Theme.shape.full
        color: Theme.withAlpha(Theme.color.surfaceContainerHigh, 0.75)
        border.width: 1
        border.color: Theme.withAlpha(Theme.color.outlineVariant, 0.45)

        Text {
            id: dateText
            anchors.centerIn: parent
            text: Qt.formatDateTime(sysClock.date, "dddd, MMMM d")
            color: Theme.color.primary
            font.family: Theme.typography.titleMedium.family
            font.pixelSize: Theme.typography.titleMedium.size
            font.weight: Font.DemiBold
        }
    }
}
