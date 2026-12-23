import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../common"
import "../../common/components"
import "../../services"
import "../notifications"
import "."

Item {
    id: root

    property bool isOpen: true
    readonly property int popupWidth: 392
    readonly property string anchorSection: ConfigService.moduleSection("menuButton") || ConfigService.moduleSection("status") || "right"
    readonly property real anchorX: ShellState.statusPillCenterX

    implicitHeight: mainColumn.implicitHeight + Theme.spacing.lg * 2

    property bool powerViewOpen: false
    property string pendingPowerAction: ""

    Component.onCompleted: {
        if (root.isOpen && !nightLightCheckProc.running)
            nightLightCheckProc.running = true;
    }

    onIsOpenChanged: {
        if (root.isOpen) {
            if (!nightLightCheckProc.running)
                nightLightCheckProc.running = true;
        } else {
            root.powerViewOpen = false;
            root.pendingPowerAction = "";
            confirmResetTimer.stop();
        }
    }

    Process {
        id: nightLightCheckProc
        command: ["sh", "-c", "pgrep -x hyprsunset >/dev/null 2>&1 && echo 1 || echo 0"]
        stdout: SplitParser {
            onRead: line => {
                ShellState.nightLightEnabled = line.trim() === "1";
            }
        }
    }

    Process {
        id: nightLightToggleProc
    }

    function toggleNightLight() {
        if (nightLightToggleProc.running)
            return;
        const next = !ShellState.nightLightEnabled;
        ShellState.nightLightEnabled = next;
        nightLightToggleProc.command = [
            "sh", "-c",
            next
                ? "pkill -x hyprsunset; nohup hyprsunset -t 4500 >/dev/null 2>&1 &"
                : "pkill -x hyprsunset"
        ];
        nightLightToggleProc.running = true;
    }

    Timer {
        id: confirmResetTimer
        interval: 4000
        repeat: false
        onTriggered: root.pendingPowerAction = ""
    }

    function triggerPowerAction(actionId, cmd, requireConfirm) {
        if (requireConfirm && root.pendingPowerAction !== actionId) {
            root.pendingPowerAction = actionId;
            confirmResetTimer.restart();
            return;
        }
        root.pendingPowerAction = "";
        confirmResetTimer.stop();
        ShellState.closeAllPopups();
        Quickshell.execDetached(cmd);
    }

    ColumnLayout {
        id: mainColumn
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.spacing.lg
        spacing: Theme.spacing.md

            // 1. Header Bar: User / Battery Summary + Theme Mode & Close Action
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 38
                    implicitHeight: 38
                    radius: Theme.shape.full
                    color: Theme.color.primaryContainer

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "person"
                        iconSize: 20
                        fill: 1.0
                        color: Theme.color.onPrimaryContainer
                    }
                }

                ColumnLayout {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 1

                    Text {
                        text: {
                            const u = Quickshell.env("USER") || "Session";
                            return u.charAt(0).toUpperCase() + u.slice(1);
                        }
                        color: Theme.color.onSurface
                        font.family: Theme.typography.titleSmall.family
                        font.pixelSize: Theme.typography.titleSmall.size
                        font.weight: Font.Bold
                    }

                    Text {
                        visible: BatteryService.available
                        text: BatteryService.percentage + "% • " + BatteryService.timeRemainingText
                        color: Theme.color.onSurfaceVariant
                        font.family: Theme.typography.labelSmall.family
                        font.pixelSize: Theme.typography.labelSmall.size
                        font.features: Theme.typography.tabularNums
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.minimumWidth: Theme.spacing.md
                }

                // Open Shell Settings Window
                ExpressiveIconButton {
                    Layout.alignment: Qt.AlignVCenter
                    size: 36
                    iconSize: 19
                    icon: "tune"
                    variant: "tonal"
                    onClicked: {
                        ShellState.closeAllPopups();
                        ShellState.settingsOpen = true;
                    }
                }

                // Lock Screen
                ExpressiveIconButton {
                    Layout.alignment: Qt.AlignVCenter
                    size: 36
                    iconSize: 19
                    icon: "lock"
                    variant: "tonal"
                    onClicked: root.triggerPowerAction("lock", ["loginctl", "lock-session"], false)
                }

                // Session & Power Menu
                ExpressiveIconButton {
                    id: ccPowerBtn
                    Layout.alignment: Qt.AlignVCenter
                    size: 36
                    iconSize: 19
                    icon: "power_settings_new"
                    variant: "tonal"
                    active: root.powerViewOpen
                    contentColorOverride: root.powerViewOpen ? Theme.color.onSecondaryContainer : Theme.color.error
                    onClicked: {
                        root.powerViewOpen = !root.powerViewOpen;
                        if (!root.powerViewOpen) {
                            root.pendingPowerAction = "";
                            confirmResetTimer.stop();
                        }
                    }
                }

                ExpressiveIconButton {
                    Layout.alignment: Qt.AlignVCenter
                    size: 36
                    iconSize: 19
                    icon: "close"
                    variant: "filled"
                    onClicked: ShellState.closeAllPopups()
                }
            }

            // Main Control Center content
            ColumnLayout {
                visible: !root.powerViewOpen
                Layout.fillWidth: true
                spacing: Theme.spacing.md

                // Quick Desktop Launchers (Apps, Clipboard, Capture & Tools)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.xs

                    ExpressiveButton {
                        Layout.fillWidth: true
                        sizeSpec: "xs"
                        variant: "tonal"
                        icon: "apps"
                        text: "Apps"
                        onClicked: ShellState.toggleLauncher(ShellState.activeMenuScreen)
                    }

                    ExpressiveButton {
                        Layout.fillWidth: true
                        sizeSpec: "xs"
                        variant: "tonal"
                        icon: "content_paste"
                        text: "Clipboard"
                        onClicked: ShellState.toggleBarMenu("clipboard", ShellState.statusPillCenterX, ShellState.activeMenuScreen)
                    }

                    ExpressiveButton {
                        Layout.fillWidth: true
                        sizeSpec: "xs"
                        variant: "tonal"
                        icon: "screenshot"
                        text: "Tools"
                        onClicked: ShellState.toggleBarMenu("tools", ShellState.statusPillCenterX, ShellState.activeMenuScreen)
                    }
                }

                // 2. Expressive Quick Settings 2x3 Grid
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: Theme.spacing.sm
                columnSpacing: Theme.spacing.sm

                QuickTile {
                    icon: NetworkBluetooth.networkIcon
                    title: "Wi-Fi"
                    subtitle: NetworkBluetooth.ethernetConnected
                        ? "Ethernet"
                        : (NetworkBluetooth.wifiEnabled ? NetworkBluetooth.wifiSsid : "Off")
                    active: NetworkBluetooth.wifiEnabled || NetworkBluetooth.ethernetConnected
                    onClicked: NetworkBluetooth.toggleWifi()
                }

                QuickTile {
                    icon: NetworkBluetooth.bluetoothIcon
                    title: "Bluetooth"
                    subtitle: NetworkBluetooth.btEnabled
                        ? (NetworkBluetooth.btConnectedCount > 0 ? (NetworkBluetooth.btConnectedCount + " connected") : "On")
                        : "Off"
                    active: NetworkBluetooth.btEnabled
                    onClicked: NetworkBluetooth.toggleBluetooth()
                }

                QuickTile {
                    icon: Theme.mode === "dark" ? "dark_mode" : "light_mode"
                    title: "Dark Mode"
                    subtitle: Theme.mode === "dark" ? "On" : "Off"
                    active: Theme.mode === "dark"
                    onClicked: ConfigService.setSetting("themeMode", Theme.mode === "dark" ? "light" : "dark")
                }

                QuickTile {
                    icon: "bedtime"
                    title: "Blue Light"
                    subtitle: ShellState.nightLightEnabled ? "On (4500K)" : "Off"
                    active: ShellState.nightLightEnabled
                    onClicked: root.toggleNightLight()
                }

                QuickTile {
                    icon: NotificationService.dnd ? "do_not_disturb_on" : "notifications"
                    title: "Do Not Disturb"
                    subtitle: NotificationService.dnd ? "Silent" : "Alerts On"
                    active: NotificationService.dnd
                    onClicked: NotificationService.toggleDnd()
                }

                QuickTile {
                    icon: BatteryService.powerProfileIcon
                    title: "Power Mode"
                    subtitle: BatteryService.powerProfileName
                    active: BatteryService.powerProfileName !== "Balanced"
                    onClicked: BatteryService.cyclePowerProfile()
                }
            }

            // 3. Volume & Brightness Expressive Sliders
            VolumeBrightness {}

            // 4. MPRIS Media Player Card
            MediaCard {}

            // 5. Notification Center Section
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    verticalAlignment: Text.AlignVCenter
                    text: "Notifications"
                    color: Theme.color.onSurface
                    font.family: Theme.typography.titleSmall.family
                    font.pixelSize: Theme.typography.titleSmall.size
                    font.weight: Font.DemiBold
                }

                Rectangle {
                    visible: NotificationService.unreadCount > 0
                    Layout.alignment: Qt.AlignVCenter
                    implicitHeight: 20
                    implicitWidth: Math.max(20, countText.implicitWidth + 12)
                    radius: Theme.shape.full
                    color: Theme.color.secondaryContainer

                    Text {
                        id: countText
                        anchors.centerIn: parent
                        text: NotificationService.unreadCount.toString()
                        color: Theme.color.onSecondaryContainer
                        font.family: Theme.typography.labelSmall.family
                        font.pixelSize: Theme.typography.labelSmall.size
                        font.weight: Font.Bold
                        font.features: Theme.typography.tabularNums
                    }
                }

                Item { Layout.fillWidth: true }

                ExpressiveButton {
                    Layout.alignment: Qt.AlignVCenter
                    visible: NotificationService.unreadCount > 0
                    sizeSpec: "xs"
                    text: "Clear all"
                    icon: "clear_all"
                    variant: "tonal"
                    onClicked: NotificationService.clearHistory()
                }
            }

            // Empty Notifications Placeholder
            ExpressiveSurface {
                visible: NotificationService.unreadCount === 0
                Layout.fillWidth: true
                implicitHeight: 88
                baseRadius: Theme.shape.extraLarge
                surfaceColor: Theme.color.surfaceContainerHigh
                outlineColor: Theme.withAlpha(Theme.color.outlineVariant, 0.4)
                outlineWidth: 1

                RowLayout {
                    anchors.centerIn: parent
                    spacing: Theme.spacing.md

                    Rectangle {
                        implicitWidth: 36
                        implicitHeight: 36
                        radius: Theme.shape.full
                        color: Theme.color.secondaryContainer

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: NotificationService.dnd ? "do_not_disturb_on" : "notifications_paused"
                            iconSize: 18
                            fill: 1.0
                            color: Theme.color.onSecondaryContainer
                        }
                    }

                    ColumnLayout {
                        spacing: 1

                        Text {
                            text: "All caught up"
                            color: Theme.color.onSurface
                            font.family: Theme.typography.titleSmall.family
                            font.pixelSize: Theme.typography.titleSmall.size
                            font.weight: Font.DemiBold
                        }

                        Text {
                            text: NotificationService.dnd ? "Do Not Disturb is on" : "No new notifications"
                            color: Theme.color.onSurfaceVariant
                            font.family: Theme.typography.bodySmall.family
                            font.pixelSize: Theme.typography.bodySmall.size
                        }
                    }
                }
            }

            // Scrollable Notification History List
            ListView {
                id: notifHistoryList
                visible: NotificationService.unreadCount > 0
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(280, contentHeight)
                spacing: Theme.spacing.sm
                clip: true
                flickableDirection: Flickable.VerticalFlick
                boundsBehavior: Flickable.DragOverBounds
                model: NotificationService.historyModel

                add: Transition {
                    ParallelAnimation {
                        NumberAnimation {
                            property: "opacity"
                            from: 0.0
                            to: 1.0
                            duration: Theme.motion.enabled ? 200 : 0
                            easing.type: Easing.OutCubic
                        }
                        NumberAnimation {
                            property: "x"
                            from: 24
                            to: 0
                            duration: Theme.motion.enabled ? 240 : 0
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                displaced: Transition {
                    NumberAnimation {
                        properties: "y"
                        duration: Theme.motion.enabled ? 240 : 0
                        easing.type: Easing.OutCubic
                    }
                }

                move: Transition {
                    NumberAnimation {
                        properties: "y"
                        duration: Theme.motion.enabled ? 240 : 0
                        easing.type: Easing.OutCubic
                    }
                }

                delegate: Item {
                    id: historySlot
                    required property int notifId
                    required property string appName
                    required property string appIcon
                    required property string summary
                    required property string body
                    required property int urgency
                    required property string timestamp

                    width: notifHistoryList.width
                    height: historyCard.implicitHeight

                    NotificationCard {
                        id: historyCard
                        width: parent.width
                        notifId: historySlot.notifId
                        appName: historySlot.appName
                        appIcon: historySlot.appIcon
                        summary: historySlot.summary
                        body: historySlot.body
                        urgency: historySlot.urgency
                        timestamp: historySlot.timestamp
                        compact: true

                        onDismissed: id => NotificationService.dismissNotification(id)
                    }
                }
            }
            }

            // Session & Power view (replaces main content in-place)
            ColumnLayout {
                visible: root.powerViewOpen
                Layout.fillWidth: true
                spacing: Theme.spacing.xs

                RowLayout {
                    Layout.fillWidth: true
                    Layout.bottomMargin: Theme.spacing.xs
                    spacing: Theme.spacing.sm

                    ExpressiveIconButton {
                        size: 30
                        iconSize: 17
                        sizeSpec: "xs"
                        variant: "tonal"
                        icon: "chevron_left"
                        onClicked: {
                            root.powerViewOpen = false;
                            root.pendingPowerAction = "";
                            confirmResetTimer.stop();
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "Session & Power"
                        color: Theme.color.onSurface
                        font.family: Theme.typography.titleSmall.family
                        font.pixelSize: Theme.typography.titleSmall.size
                        font.weight: Font.Bold
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    rowSpacing: Theme.spacing.sm
                    columnSpacing: Theme.spacing.sm

                    Repeater {
                        model: [
                            { id: "suspend", label: "Suspend", icon: "bedtime", cmd: ["systemctl", "suspend"], confirm: true, danger: false },
                            { id: "logout", label: "Log Out", icon: "logout", cmd: ["hyprctl", "dispatch", "hl.dsp.exit()"], confirm: true, danger: false },
                            { id: "reboot", label: "Reboot", icon: "restart_alt", cmd: ["systemctl", "reboot"], confirm: true, danger: true },
                            { id: "poweroff", label: "Power Off", icon: "power_settings_new", cmd: ["systemctl", "poweroff"], confirm: true, danger: true }
                        ]

                        delegate: ExpressiveSurface {
                            required property var modelData
                            readonly property bool isPending: root.pendingPowerAction === modelData.id

                            Layout.fillWidth: true
                            implicitHeight: 54
                            interactive: true
                            active: isPending

                            baseRadius: Theme.shape.large
                            activeRadius: Theme.shape.medium
                            pressedRadius: Theme.shape.small

                            surfaceColor: {
                                if (isPending)
                                    return modelData.danger ? Theme.color.errorContainer : Theme.color.primaryContainer;
                                return Theme.color.surfaceContainerHigh;
                            }
                            stateColor: isPending
                                ? (modelData.danger ? Theme.color.onErrorContainer : Theme.color.onPrimaryContainer)
                                : Theme.color.onSurface

                            onClicked: root.triggerPowerAction(modelData.id, modelData.cmd, modelData.confirm)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theme.spacing.sm
                                anchors.rightMargin: Theme.spacing.sm
                                spacing: Theme.spacing.sm

                                Rectangle {
                                    Layout.alignment: Qt.AlignVCenter
                                    implicitWidth: 32
                                    implicitHeight: 32
                                    radius: Theme.shape.full
                                    color: {
                                        if (isPending)
                                            return modelData.danger ? Theme.color.error : Theme.color.primary;
                                        if (modelData.danger)
                                            return Theme.withAlpha(Theme.color.error, 0.14);
                                        return Theme.color.surfaceContainer;
                                    }

                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: isPending ? "check" : modelData.icon
                                        iconSize: 17
                                        fill: isPending ? 1.0 : 0.0
                                        color: {
                                            if (isPending)
                                                return modelData.danger ? Theme.color.onError : Theme.color.onPrimary;
                                            if (modelData.danger)
                                                return Theme.color.error;
                                            return Theme.color.onSurfaceVariant;
                                        }
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: isPending ? "Confirm?" : modelData.label
                                    color: {
                                        if (isPending)
                                            return modelData.danger ? Theme.color.onErrorContainer : Theme.color.onPrimaryContainer;
                                        return Theme.color.onSurface;
                                    }
                                    font.family: Theme.typography.labelLarge.family
                                    font.pixelSize: Theme.typography.labelLarge.size
                                    font.weight: isPending ? Font.Bold : Font.DemiBold
                                }
                            }
                        }
                    }
                }
            }
        }
    }
