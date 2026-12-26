//@ pragma UseQApplication
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "common"
import "common/components"
import "services"
import "modules"

ShellRoot {
    id: root

    // Render full-screen Greeter surface on all connected monitors.
    // The primary monitor (index 0) hosts the interactive AuthCard, SessionSelector, and PowerBar.
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: greeterWindow
            required property ShellScreen modelData

            readonly property bool isPrimary: Quickshell.screens.length === 0
                || greeterWindow.modelData === Quickshell.screens[0]

            screen: greeterWindow.modelData

            WlrLayershell.namespace: "quickshell-greeter"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: greeterWindow.isPrimary
                ? WlrKeyboardFocus.Exclusive
                : WlrKeyboardFocus.None
            exclusiveZone: -1

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            color: Theme.color.surfaceContainerLowest

            // 1. Expressive Ambient Wallpaper & M3 Orbs
            GreeterBackground {}

            // 2. Central Column (Ambient Clock + AuthCard on primary screen, Ambient Clock only on secondary screens)
            ColumnLayout {
                anchors.centerIn: parent
                spacing: Theme.spacing.xl

                AmbientClock {
                    Layout.alignment: Qt.AlignHCenter
                }

                Loader {
                    id: authCardLoader
                    active: greeterWindow.isPrimary
                    visible: greeterWindow.isPrimary
                    Layout.alignment: Qt.AlignHCenter
                    sourceComponent: AuthCard {}
                    onLoaded: {
                        if (item)
                            Qt.callLater(() => { if (authCardLoader.item) authCardLoader.item.focusPassword(); });
                    }
                }
            }

            // Handle Escape to close session dropdown before forwarding to password field
            Keys.onEscapePressed: event => {
                if (bottomBarLoader.item && bottomBarLoader.item.sessionExpanded) {
                    bottomBarLoader.item.closeSessionSelector();
                    if (authCardLoader.item)
                        authCardLoader.item.focusPassword();
                    event.accepted = true;
                }
            }

            // Dismiss open session dropdown when clicking outside
            MouseArea {
                anchors.fill: parent
                z: 5
                enabled: bottomBarLoader.item ? bottomBarLoader.item.sessionExpanded : false
                onClicked: {
                    if (bottomBarLoader.item)
                        bottomBarLoader.item.closeSessionSelector();
                    if (authCardLoader.item)
                        authCardLoader.item.focusPassword();
                }
            }

            // 3. Bottom Bar Controls (Primary Monitor Only, lazy-loaded)
            Loader {
                id: bottomBarLoader
                active: greeterWindow.isPrimary
                visible: greeterWindow.isPrimary
                z: 10
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: Theme.spacing.xl
                height: 48

                sourceComponent: Item {
                    readonly property bool sessionExpanded: sessionSelector.expanded
                    function closeSessionSelector() {
                        sessionSelector.expanded = false;
                    }

                    SessionSelector {
                        id: sessionSelector
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        onSessionSelected: {
                            if (authCardLoader.item)
                                authCardLoader.item.focusPassword();
                        }
                    }

                    // Standalone preview exit button when testing outside of greetd
                    ExpressiveButton {
                        visible: !GreeterService.isLiveGreetd
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        icon: "exit_to_app"
                        text: "Exit Preview"
                        variant: "tonal"
                        onClicked: Qt.quit()
                    }

                    PowerBar {
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                    }
                }
            }
        }
    }
}
