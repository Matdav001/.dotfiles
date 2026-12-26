import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import "../../common"
import "../../common/components"
import "../../services"

// Material 3 Expressive Notification Card (swipe-to-dismiss + animated close)
Item {
    id: root

    property int notifId: 0
    property string appName: "System"
    property string appIcon: ""
    property string summary: ""
    property string body: ""
    property int urgency: NotificationUrgency.Normal
    property string timestamp: ""
    property bool compact: false

    signal dismissed(int id)

    readonly property bool isCritical: root.urgency === NotificationUrgency.Critical
    readonly property int padH: root.compact ? Theme.spacing.md : Theme.spacing.lg
    readonly property int padV: root.compact ? Theme.spacing.sm + 2 : Theme.spacing.md + 2

    property bool _swiping: false
    property bool _closing: false
    property real _swipeX: 0

    onNotifIdChanged: {
        closeTimer.stop();
        root._closing = false;
        root._swiping = false;
        root._swipeX = 0;
    }

    function dismissAnimated(direction) {
        if (root._closing)
            return;
        root._closing = true;
        root._swiping = false;
        const dir = direction < 0 ? -1 : 1;
        root._swipeX = dir * 96;
        if (!Theme.motion.enabled) {
            root.dismissed(root.notifId);
            return;
        }
        closeTimer.restart();
    }

    implicitWidth: 364
    implicitHeight: contentRow.implicitHeight + root.padV * 2

    Timer {
        id: closeTimer
        interval: 190
        repeat: false
        onTriggered: root.dismissed(root.notifId)
    }

    Behavior on _swipeX {
        enabled: !root._swiping
        NumberAnimation {
            duration: Theme.motion.enabled ? 180 : 0
            easing.type: Easing.OutCubic
        }
    }

    ExpressiveSurface {
        id: cardSurface
        width: parent.width
        height: parent.height
        x: root._swipeX
        opacity: {
            if (root._closing)
                return 0.0;
            const dragProgress = Math.min(1.0, Math.abs(root._swipeX) / Math.max(1, root.width * 0.85));
            return Math.max(0.15, 1.0 - dragProgress * 0.85);
        }
        scale: root._closing ? 0.96 : 1.0

        Behavior on opacity {
            enabled: !root._swiping
            NumberAnimation {
                duration: Theme.motion.enabled ? 170 : 0
                easing.type: Easing.OutCubic
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.motion.enabled ? 180 : 0
                easing.type: Easing.OutCubic
            }
        }

        interactive: false
        baseRadius: Theme.shape.extraLarge
        surfaceColor: root.isCritical
            ? Qt.tint(Theme.color.surfaceContainerHigh, Theme.withAlpha(Theme.color.error, 0.07))
            : Theme.color.surfaceContainerHigh
        stateColor: Theme.color.onSurface
        outlineColor: root.isCritical
            ? Theme.withAlpha(Theme.color.error, 0.35)
            : Theme.withAlpha(Theme.color.outlineVariant, root.compact ? 0.40 : 0.45)
        outlineWidth: 1

        // Horizontal swipe-to-dismiss gesture (does not trigger on simple click)
        DragHandler {
            id: swipeHandler
            target: null
            yAxis.enabled: false
            enabled: !root._closing
            dragThreshold: 8

            onActiveChanged: {
                if (active) {
                    root._swiping = true;
                } else {
                    root._swiping = false;
                    const threshold = root.width * 0.30;
                    if (!root.compact) {
                        if (root._swipeX > threshold)
                            root.dismissAnimated(1);
                        else
                            root._swipeX = 0;
                    } else if (Math.abs(root._swipeX) > threshold) {
                        root.dismissAnimated(root._swipeX >= 0 ? 1 : -1);
                    } else {
                        root._swipeX = 0;
                    }
                }
            }

            onTranslationChanged: {
                if (active && !root._closing) {
                    const dx = translation.x;
                    // On top-right toasts, allow full right swipe off-screen and soft rubber-band left
                    root._swipeX = (!root.compact && dx < 0) ? Math.max(-16, dx * 0.18) : dx;
                }
            }
        }

        RowLayout {
            id: contentRow
            anchors.fill: parent
            anchors.leftMargin: root.padH
            anchors.rightMargin: root.padH - 4
            anchors.topMargin: root.padV
            anchors.bottomMargin: root.padV
            spacing: Theme.spacing.md

            // M3 Leading Circular Avatar / App Icon Badge (40dp toast, 34dp compact)
            Rectangle {
                Layout.alignment: Qt.AlignTop
                Layout.topMargin: 2
                implicitWidth: root.compact ? 34 : 40
                implicitHeight: root.compact ? 34 : 40
                radius: Theme.shape.full
                color: root.isCritical ? Theme.withAlpha(Theme.color.error, 0.16) : Theme.color.primaryContainer
                clip: true

                Image {
                    id: appIconImg
                    anchors.centerIn: parent
                    width: root.compact ? 20 : 24
                    height: root.compact ? 20 : 24
                    sourceSize: Qt.size(48, 48)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    smooth: true
                    source: {
                        if (!root.appIcon)
                            return "";
                        if (root.appIcon.startsWith("file://"))
                            return root.appIcon;
                        if (root.appIcon.startsWith("/"))
                            return "file://" + root.appIcon;
                        return Quickshell.iconPath(root.appIcon, true);
                    }
                    visible: source.toString() !== "" && appIconImg.status === Image.Ready
                }

                MaterialSymbol {
                    anchors.centerIn: parent
                    visible: !appIconImg.visible
                    icon: root.isCritical ? "priority_high" : "notifications"
                    iconSize: root.compact ? 18 : 20
                    fill: 1.0
                    color: root.isCritical ? Theme.color.error : Theme.color.onPrimaryContainer
                }
            }

            // Main Text Column (Eyebrow metadata -> Headline summary -> Body)
            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 2

                // Eyebrow: App Name • Timestamp
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.xs

                    Text {
                        text: root.appName
                        elide: Text.ElideRight
                        Layout.maximumWidth: 180
                        color: root.isCritical ? Theme.color.error : Theme.color.primary
                        font.family: Theme.typography.labelSmall.family
                        font.pixelSize: Theme.typography.labelSmall.size
                        font.weight: Font.DemiBold
                        font.letterSpacing: Theme.typography.labelSmall.letterSpacing
                    }

                    Text {
                        visible: root.timestamp !== ""
                        text: "•"
                        color: Theme.color.outline
                        font.family: Theme.typography.labelSmall.family
                        font.pixelSize: Theme.typography.labelSmall.size
                    }

                    Text {
                        visible: root.timestamp !== ""
                        text: root.timestamp
                        color: Theme.color.onSurfaceVariant
                        font.family: Theme.typography.labelSmall.family
                        font.pixelSize: Theme.typography.labelSmall.size
                        font.features: Theme.typography.tabularNums
                    }

                    Item { Layout.fillWidth: true }
                }

                // Headline Summary
                Text {
                    visible: root.summary !== ""
                    Layout.fillWidth: true
                    text: root.summary
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    color: Theme.color.onSurface
                    font.family: Theme.typography.titleSmall.family
                    font.pixelSize: Theme.typography.titleSmall.size
                    font.weight: Font.DemiBold
                }

                // Body Text
                Text {
                    visible: root.body !== ""
                    Layout.fillWidth: true
                    Layout.topMargin: 1
                    text: NotificationService.sanitizeBody(root.body)
                    textFormat: Text.StyledText
                    wrapMode: Text.Wrap
                    maximumLineCount: root.compact ? 2 : 4
                    elide: Text.ElideRight
                    lineHeight: 1.25
                    color: Theme.color.onSurfaceVariant
                    font.family: Theme.typography.bodyMedium.family
                    font.pixelSize: root.compact ? Theme.typography.bodySmall.size : Theme.typography.bodyMedium.size
                }
            }

            // Trailing M3 Dismiss Button (only button or swipe dismisses)
            ExpressiveIconButton {
                Layout.alignment: Qt.AlignTop
                size: 28
                iconSize: 16
                sizeSpec: "xs"
                icon: "close"
                variant: "standard"
                onClicked: root.dismissAnimated(1)
            }
        }
    }
}
