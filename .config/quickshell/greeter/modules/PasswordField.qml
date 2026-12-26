import QtQuick
import QtQuick.Layouts
import "../common"
import "../common/components"
import "../services"

FocusScope {
    id: root

    property bool revealPassword: false

    signal submitted(string secret)

    implicitWidth: 320
    implicitHeight: 54
    focus: true

    function focusInput() {
        Qt.callLater(() => {
            if (passwordInput && passwordInput.enabled)
                passwordInput.forceActiveFocus();
        });
    }

    function clear() {
        passwordInput.text = "";
        root.revealPassword = false;
    }

    function _submitCurrent() {
        const secret = passwordInput.text;
        passwordInput.text = "";
        root.revealPassword = false;
        root.submitted(secret);
    }

    Connections {
        target: GreeterService
        function onFailureCounterChanged() {
            root.clear();
            if (Theme.motion.enabled)
                shakeAnim.restart();
            root.focusInput();
        }
        function onClearInputRequested() {
            root.clear();
            root.focusInput();
        }
        function onSelectedUserChanged() {
            root.clear();
            root.focusInput();
        }
    }

    SequentialAnimation {
        id: shakeAnim
        NumberAnimation { target: fieldSurface; property: "x"; to: -12; duration: 50; easing.type: Easing.OutQuad }
        NumberAnimation { target: fieldSurface; property: "x"; to: 12; duration: 60; easing.type: Easing.InOutQuad }
        NumberAnimation { target: fieldSurface; property: "x"; to: -8; duration: 55; easing.type: Easing.InOutQuad }
        NumberAnimation { target: fieldSurface; property: "x"; to: 6; duration: 50; easing.type: Easing.InOutQuad }
        NumberAnimation { target: fieldSurface; property: "x"; to: 0; duration: 60; easing.type: Easing.OutCubic }
    }

    ExpressiveSurface {
        id: fieldSurface
        width: parent.width
        height: parent.height
        x: 0

        // M (54dp) spec from Theme.components.button.m
        baseRadius: Theme.shape.full
        activeRadius: Theme.components.button.m.squareRadius
        pressedRadius: Theme.components.button.m.pressedRadius
        active: passwordInput.activeFocus

        surfaceColor: Theme.color.surfaceContainerHighest
        outlineColor: {
            if (GreeterService.errorMessage !== "")
                return Theme.color.error;
            if (passwordInput.activeFocus)
                return Theme.color.primary;
            return Theme.withAlpha(Theme.color.outlineVariant, 0.55);
        }
        outlineWidth: passwordInput.activeFocus || GreeterService.errorMessage !== "" ? 2 : 1

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            onClicked: root.focusInput()
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.spacing.md
            anchors.rightMargin: Theme.spacing.sm
            spacing: Theme.spacing.sm

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: 20
                icon: GreeterService.authenticating ? "hourglass_top" : "lock"
                iconSize: 20
                fill: passwordInput.activeFocus ? 1.0 : 0.0
                color: GreeterService.errorMessage !== "" ? Theme.color.error : Theme.color.primary
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Text {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                    visible: passwordInput.text.length === 0
                    text: GreeterService.promptText
                    color: Theme.color.onSurfaceVariant
                    font.family: Theme.typography.bodyMedium.family
                    font.pixelSize: Theme.typography.bodyMedium.size
                }

                TextInput {
                    id: passwordInput
                    anchors.fill: parent
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    focus: true
                    enabled: !GreeterService.authenticating && !GreeterService.launching
                    color: Theme.color.onSurface
                    selectionColor: Theme.color.primaryContainer
                    selectedTextColor: Theme.color.onPrimaryContainer
                    echoMode: (root.revealPassword || GreeterService.echoResponse)
                        ? TextInput.Normal
                        : TextInput.Password
                    passwordCharacter: "●"
                    font.family: Theme.typography.bodyLarge.family
                    font.pixelSize: Theme.typography.bodyLarge.size

                    onEnabledChanged: {
                        if (enabled)
                            root.focusInput();
                    }

                    Keys.onReturnPressed: event => {
                        root._submitCurrent();
                        event.accepted = true;
                    }
                    Keys.onEnterPressed: event => {
                        root._submitCurrent();
                        event.accepted = true;
                    }
                    Keys.onEscapePressed: event => {
                        root.clear();
                        GreeterService.cancel();
                        event.accepted = true;
                    }
                }
            }

            // Show / Hide password toggle button
            ExpressiveIconButton {
                Layout.alignment: Qt.AlignVCenter
                size: 34
                iconSize: 18
                icon: root.revealPassword ? "visibility_off" : "visibility"
                active: root.revealPassword
                variant: "standard"
                onClicked: {
                    root.revealPassword = !root.revealPassword;
                    root.focusInput();
                }
            }

            // Submit / Unlock arrow button
            ExpressiveIconButton {
                Layout.alignment: Qt.AlignVCenter
                size: 38
                iconSize: 20
                icon: GreeterService.launching ? "check" : "arrow_forward"
                active: passwordInput.text.length > 0 || GreeterService.launching
                variant: "filled"
                disabled: GreeterService.authenticating || GreeterService.launching
                onClicked: root._submitCurrent()
            }
        }
    }
}
