import QtQuick
import QtQuick.Layouts
import "../.."
import ".."

ColumnLayout {
    id: sliderRow

    property string title: ""
    property string subtitle: ""
    property string settingKey: ""
    property real fromValue: 0
    property real toValue: 100
    property real currentValue: 0
    property string unitSuffix: ""
    property real stepSize: 1
    property bool controlEnabled: true
    property int decimals: 0
    signal valueChangedByUser(real newValue)

    Layout.fillWidth: true
    spacing: Theme.spacing.xs

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            Text {
                Layout.fillWidth: true
                text: sliderRow.title
                color: Theme.color.onSurface
                font.family: Theme.typography.bodyMedium.family
                font.pixelSize: Theme.typography.bodyMedium.size
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                visible: sliderRow.subtitle !== ""
                text: sliderRow.subtitle
                wrapMode: Text.Wrap
                color: Theme.color.onSurfaceVariant
                font.family: Theme.typography.bodySmall.family
                font.pixelSize: Theme.typography.bodySmall.size
            }
        }

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            implicitHeight: 24
            implicitWidth: valueBadge.implicitWidth + 14
            radius: Theme.shape.full
            color: Theme.color.secondaryContainer

            Text {
                id: valueBadge
                anchors.centerIn: parent
                text: {
                    const safe = Number.isFinite(sliderRow.currentValue) ? sliderRow.currentValue : 0;
                    return (sliderRow.decimals > 0 ? safe.toFixed(sliderRow.decimals) : Math.round(safe)) + sliderRow.unitSuffix;
                }
                color: Theme.color.onSecondaryContainer
                font.family: Theme.typography.labelMedium.family
                font.pixelSize: Theme.typography.labelMedium.size
                font.weight: Font.Bold
                font.features: Theme.typography.tabularNums
            }
        }
    }

    ExpressiveSlider {
        Layout.fillWidth: true
        enabled: sliderRow.controlEnabled
        acceptWheel: false
        from: sliderRow.fromValue
        to: sliderRow.toValue
        stepSize: sliderRow.stepSize
        value: Number.isFinite(sliderRow.currentValue) ? sliderRow.currentValue : sliderRow.fromValue
        onMoved: newValue => {
            const safeStep = sliderRow.stepSize > 0 ? sliderRow.stepSize : 1;
            const factor = Math.pow(10, sliderRow.decimals);
            const raw = Math.round((Math.round(newValue / safeStep) * safeStep) * factor) / factor;
            const clamped = Math.max(sliderRow.fromValue, Math.min(sliderRow.toValue, raw));
            if (sliderRow.settingKey !== "")
                ConfigService.setSetting(sliderRow.settingKey, clamped);
            sliderRow.valueChangedByUser(clamped);
        }
    }
}
