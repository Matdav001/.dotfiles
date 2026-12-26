import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."
import "."
import "settings"

Rectangle {
    id: root

    color: Theme.color.surface

    Behavior on color {
        ColorAnim { speed: "short" }
    }

    property int activeCategory: 0
    property bool _confirmReset: false

    readonly property var categories: [
        { id: "appearance",    label: "Appearance",       icon: "palette",              page: "settings/pages/AppearancePage.qml"    },
        { id: "displays",      label: "Displays",         icon: "desktop_windows",      page: "settings/pages/DisplaysPage.qml"      },
        { id: "input",         label: "Input",            icon: "keyboard_command_key", page: "settings/pages/InputPage.qml"         },
        { id: "hyprland",      label: "Hyprland & Binds", icon: "layers",               page: "settings/pages/HyprlandPage.qml"      },
        { id: "network",       label: "Network & Wi-Fi",  icon: "wifi",                 page: "settings/pages/NetworkPage.qml"       },
        { id: "bluetooth",     label: "Bluetooth",        icon: "bluetooth",            page: "settings/pages/BluetoothPage.qml"     },
        { id: "sound",         label: "Sound",            icon: "volume_up",            page: "settings/pages/SoundPage.qml"         },
        { id: "notifications", label: "Notifications",    icon: "notifications",        page: "settings/pages/NotificationsPage.qml" },
        { id: "power",         label: "Power & Battery",  icon: "bolt",                 page: "settings/pages/PowerPage.qml"         },
        { id: "system",        label: "System & Time",    icon: "info",                 page: "settings/pages/SystemPage.qml"        }
    ]

    function handleEscape() {
        if (root._confirmReset) {
            root._confirmReset = false;
            resetConfirmTimer.stop();
            return true;
        }
        if (pageLoader.item && typeof pageLoader.item.handleEscape === "function")
            return pageLoader.item.handleEscape();
        return false;
    }

    SettingsBackend {
        id: backend
    }

    Timer {
        id: resetConfirmTimer
        interval: 4000
        repeat: false
        onTriggered: root._confirmReset = false
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // Left Sidebar Navigation
        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: 224
            color: Theme.color.surfaceContainerLow

            Behavior on color {
                ColorAnim { speed: "short" }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.spacing.md
                spacing: Theme.spacing.xs

                RowLayout {
                    Layout.fillWidth: true
                    Layout.bottomMargin: Theme.spacing.md
                    spacing: Theme.spacing.sm

                    Rectangle {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: 34
                        implicitHeight: 34
                        radius: Theme.shape.medium
                        color: Theme.color.primaryContainer

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: "tune"
                            iconSize: 18
                            fill: 1.0
                            color: Theme.color.onPrimaryContainer
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 0

                        Text {
                            text: "Shell Settings"
                            color: Theme.color.onSurface
                            font.family: Theme.typography.titleSmall.family
                            font.pixelSize: Theme.typography.titleSmall.size
                            font.weight: Font.Bold
                        }

                        Text {
                            text: "System & Appearance"
                            color: Theme.color.onSurfaceVariant
                            font.family: Theme.typography.labelSmall.family
                            font.pixelSize: Theme.typography.labelSmall.size
                        }
                    }
                }

                Repeater {
                    model: root.categories

                    delegate: ExpressiveSurface {
                        id: navItem
                        required property var modelData
                        required property int index

                        readonly property bool isCurrent: root.activeCategory === navItem.index

                        Layout.fillWidth: true
                        implicitHeight: 40
                        interactive: true
                        active: navItem.isCurrent
                        baseRadius: Theme.shape.full
                        activeRadius: Theme.shape.full
                        pressedRadius: Theme.shape.medium
                        surfaceColor: navItem.isCurrent ? Theme.color.secondaryContainer : "transparent"
                        stateColor: navItem.isCurrent ? Theme.color.onSecondaryContainer : Theme.color.onSurface

                        onClicked: root.activeCategory = navItem.index

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.spacing.md
                            anchors.rightMargin: Theme.spacing.md
                            spacing: Theme.spacing.sm

                            MaterialSymbol {
                                Layout.alignment: Qt.AlignVCenter
                                icon: navItem.modelData.icon
                                iconSize: 18
                                fill: navItem.isCurrent ? 1.0 : 0.0
                                color: navItem.isCurrent ? Theme.color.onSecondaryContainer : Theme.color.onSurfaceVariant
                            }

                            Text {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                verticalAlignment: Text.AlignVCenter
                                elide: Text.ElideRight
                                text: navItem.modelData.label
                                color: navItem.isCurrent ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                                font.family: Theme.typography.labelLarge.family
                                font.pixelSize: Theme.typography.labelLarge.size
                                font.weight: navItem.isCurrent ? Font.Bold : Font.Medium
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                ExpressiveButton {
                    Layout.fillWidth: true
                    sizeSpec: "s"
                    variant: root._confirmReset ? "filled" : "outlined"
                    icon: root._confirmReset ? "check" : "restart_alt"
                    text: root._confirmReset ? "Confirm Reset?" : "Reset Defaults"
                    onClicked: {
                        if (!root._confirmReset) {
                            root._confirmReset = true;
                            resetConfirmTimer.restart();
                            return;
                        }
                        root._confirmReset = false;
                        resetConfirmTimer.stop();
                        ConfigService.resetDefaults();
                    }
                }
            }
        }

        // Divider
        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            color: Theme.withAlpha(Theme.color.outlineVariant, 0.45)
        }

        // Right Content Area
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            Flickable {
                id: contentFlickable
                anchors.fill: parent
                contentWidth: width
                contentHeight: contentCol.implicitHeight + Theme.spacing.xl * 2
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                interactive: false

                property real _targetScrollY: 0
                readonly property real _maxScrollY: Math.max(0, contentHeight - height)

                on_MaxScrollYChanged: {
                    if (contentFlickable._targetScrollY > contentFlickable._maxScrollY)
                        contentFlickable._targetScrollY = contentFlickable._maxScrollY;
                    if (contentFlickable.contentY > contentFlickable._maxScrollY)
                        contentFlickable.contentY = contentFlickable._maxScrollY;
                }

                // Smooth exponential ease-out glide synced to display refresh rate
                FrameAnimation {
                    running: !vScrollBar.pressed && Math.abs(contentFlickable._targetScrollY - contentFlickable.contentY) >= 0.4
                    onTriggered: {
                        const target = Math.max(0, Math.min(contentFlickable._maxScrollY, contentFlickable._targetScrollY));
                        const diff = target - contentFlickable.contentY;
                        if (Math.abs(diff) < 0.4) {
                            contentFlickable.contentY = target;
                            contentFlickable._targetScrollY = target;
                        } else {
                            const alpha = 1.0 - Math.exp(-Math.min(frameTime, 0.05) * 18.0);
                            contentFlickable.contentY += diff * alpha;
                        }
                    }
                }

                Connections {
                    target: root
                    function onActiveCategoryChanged() {
                        contentFlickable._targetScrollY = 0;
                        contentFlickable.contentY = 0;
                    }
                }

                // Viewport wheel catcher behind contentCol (prefer angleDelta for consistent Wayland mouse wheel + touchpad speed)
                MouseArea {
                    x: 0
                    y: contentFlickable.contentY
                    width: contentFlickable.width
                    height: contentFlickable.height
                    z: -1
                    acceptedButtons: Qt.NoButton
                    onWheel: wheel => {
                        const maxY = contentFlickable._maxScrollY;
                        if (maxY <= 0) {
                            wheel.accepted = true;
                            return;
                        }
                        const base = Math.max(0, Math.min(maxY, contentFlickable._targetScrollY));
                        let step = 0;
                        if (wheel.angleDelta && wheel.angleDelta.y !== 0)
                            step = (wheel.angleDelta.y / 120.0) * 140;
                        else if (wheel.pixelDelta && wheel.pixelDelta.y !== 0)
                            step = wheel.pixelDelta.y * 2.0;
                        if (step !== 0) {
                            const next = Math.max(0, Math.min(maxY, base - step));
                            contentFlickable._targetScrollY = next;
                            if (!Theme.motion.enabled)
                                contentFlickable.contentY = next;
                        }
                        wheel.accepted = true;
                    }
                }

                ScrollBar.vertical: ScrollBar {
                    id: vScrollBar
                    policy: ScrollBar.AsNeeded
                    width: 10
                    padding: 2
                    z: 20

                    onPositionChanged: {
                        if (pressed)
                            contentFlickable._targetScrollY = contentFlickable.contentY;
                    }

                    background: Item {
                        implicitWidth: 10
                    }

                    contentItem: Rectangle {
                        implicitWidth: 6
                        radius: 3
                        color: vScrollBar.pressed
                            ? Theme.color.primary
                            : (vScrollBar.hovered ? Theme.withAlpha(Theme.color.onSurfaceVariant, 0.65) : Theme.withAlpha(Theme.color.onSurfaceVariant, 0.35))

                        Behavior on color {
                            ColorAnim { speed: "short" }
                        }
                    }
                }

                ColumnLayout {
                    id: contentCol
                    anchors.top: parent.top
                    anchors.topMargin: Theme.spacing.xl
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(760, Math.max(320, contentFlickable.width - Theme.spacing.xl * 2))
                    spacing: Theme.spacing.md

                    Text {
                        text: root.categories[root.activeCategory].label
                        color: Theme.color.onSurface
                        font.family: Theme.typography.headlineSmall.family
                        font.pixelSize: Theme.typography.headlineSmall.size
                        font.weight: Font.Bold
                    }

                    Loader {
                        id: pageLoader
                        Layout.fillWidth: true
                        Component.onCompleted: pageLoader.setSource(root.categories[root.activeCategory].page, { backend: backend })
                        Connections {
                            target: root
                            function onActiveCategoryChanged() {
                                pageLoader.setSource(root.categories[root.activeCategory].page, { backend: backend });
                            }
                        }
                    }
                }
            }
        }
    }
}
