import QtQuick
import QtQuick.Layouts
import "../common"
import "../common/components"
import "../services"

ExpressiveSurface {
    id: root

    function focusPassword() {
        pwdField.focusInput();
    }

    implicitWidth: 420
    implicitHeight: cardColumn.implicitHeight + Theme.spacing.xl * 2
    clip: true

    baseRadius: Theme.shape.extraLarge
    surfaceColor: Theme.withAlpha(Theme.color.surfaceContainerHigh, 0.90)
    outlineColor: Theme.withAlpha(Theme.color.outlineVariant, 0.55)
    outlineWidth: 1

    Behavior on implicitHeight {
        enabled: root.layoutReady && UserModel.loaded && Theme.motion.enabled
        SpatialSpring { speed: "default" }
    }

    ColumnLayout {
        id: cardColumn
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.spacing.xl
        spacing: Theme.spacing.lg

        // Header / Welcome title
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: GreeterService.launching ? "Starting session…" : "Welcome back"
                color: Theme.color.onSurface
                font.family: Theme.typography.headlineSmall.family
                font.pixelSize: Theme.typography.headlineSmall.size
                font.weight: Font.Bold
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: GreeterService.isLiveGreetd
                    ? ("Sign in to " + SessionModel.selectedName)
                    : ("Preview Mode • " + SessionModel.selectedName)
                color: Theme.color.onSurfaceVariant
                font.family: Theme.typography.bodySmall.family
                font.pixelSize: Theme.typography.bodySmall.size
            }
        }

        // User Carousel Selector
        UserCarousel {
            Layout.fillWidth: true
            onUserSelected: {
                pwdField.clear();
                pwdField.focusInput();
            }
        }

        // Password Input Pill
        PasswordField {
            id: pwdField
            Layout.fillWidth: true
            onSubmitted: secret => GreeterService.authenticate(secret)
        }

        // Error or status banner
        ExpressiveSurface {
            visible: GreeterService.errorMessage !== ""
            Layout.fillWidth: true
            implicitHeight: errRow.implicitHeight + Theme.spacing.sm * 2
            baseRadius: Theme.shape.medium
            surfaceColor: Theme.color.errorContainer

            RowLayout {
                id: errRow
                anchors.fill: parent
                anchors.margins: Theme.spacing.sm
                spacing: Theme.spacing.sm

                MaterialSymbol {
                    Layout.alignment: Qt.AlignVCenter
                    icon: "error"
                    iconSize: 18
                    fill: 1.0
                    color: Theme.color.onErrorContainer
                }

                Text {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    verticalAlignment: Text.AlignVCenter
                    text: GreeterService.errorMessage
                    wrapMode: Text.Wrap
                    color: Theme.color.onErrorContainer
                    font.family: Theme.typography.labelMedium.family
                    font.pixelSize: Theme.typography.labelMedium.size
                }
            }
        }
    }
}
