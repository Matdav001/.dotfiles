pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import "../common"

Singleton {
    id: root

    readonly property bool dnd: ConfigService.dndEnabled

    onDndChanged: {
        if (root.dnd)
            root.popupModel.clear();
    }

    // Active toast popups and persistent notification history
    property ListModel popupModel: ListModel {}
    property ListModel historyModel: ListModel {}

    // Keep reference to live Notification QObjects by ID for invoking actions/dismiss
    property var _liveNotifications: ({})

    readonly property int unreadCount: historyModel.count

    function _makeEntry(notification, nowMs) {
        const timeoutMs = (notification.expireTimeout > 0)
            ? notification.expireTimeout * 1000
            : (notification.expireTimeout === 0 ? 0 : ConfigService.notificationTimeoutMs);
        const neverExpires = (notification.urgency === NotificationUrgency.Critical) || (timeoutMs === 0);
        return {
            "notifId": notification.id,
            "appName": notification.appName || "System",
            "appIcon": notification.appIcon || "",
            "summary": notification.summary || "Notification",
            "body": notification.body || "",
            "urgency": notification.urgency,
            "timestamp": Qt.formatTime(new Date(nowMs), "HH:mm"),
            "expiresAt": neverExpires ? 0 : (nowMs + timeoutMs)
        };
    }

    function _removeFromModel(model, notifId) {
        for (let i = model.count - 1; i >= 0; --i) {
            if (model.get(i).notifId === notifId)
                model.remove(i);
        }
    }

    function _trackNotification(notification, showPopup) {
        if (!notification)
            return;
        notification.tracked = true;
        root._liveNotifications[notification.id] = notification;

        const nowMs = Date.now();
        const entry = root._makeEntry(notification, nowMs);

        // Deduplicate replacement notifications by ID
        root._removeFromModel(root.historyModel, notification.id);
        root.historyModel.insert(0, entry);
        while (root.historyModel.count > 30) {
            const evictedId = root.historyModel.get(root.historyModel.count - 1).notifId;
            root.historyModel.remove(root.historyModel.count - 1);
            root._removeFromModel(root.popupModel, evictedId);
            const liveEvicted = root._liveNotifications[evictedId];
            if (liveEvicted) {
                liveEvicted.tracked = false;
                delete root._liveNotifications[evictedId];
            }
        }

        if (showPopup && (!root.dnd || (ConfigService.criticalBypassDnd && notification.urgency === NotificationUrgency.Critical))) {
            root._removeFromModel(root.popupModel, notification.id);
            root.popupModel.insert(0, entry);
            while (root.popupModel.count > ConfigService.maxNotificationPopups) {
                root.popupModel.remove(root.popupModel.count - 1);
            }
        }

        notification.closed.connect(() => {
            root.removePopupById(notification.id);
            delete root._liveNotifications[notification.id];
        });
    }

    Component.onCompleted: {
        // Rehydrate tracked notifications preserved across shell reload
        const tracked = server.trackedNotifications ? server.trackedNotifications.values : [];
        for (let i = 0; i < tracked.length; ++i) {
            root._trackNotification(tracked[i], false);
        }
    }

    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: false
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: false
        persistenceSupported: true

        onNotification: notification => {
            root._trackNotification(notification, true);
        }
    }

    function toggleDnd() {
        const next = !root.dnd;
        ConfigService.setSetting("dndEnabled", next);
    }

    function removePopupById(notifId) {
        root._removeFromModel(root.popupModel, notifId);
    }

    function dismissNotification(notifId) {
        root._removeFromModel(root.popupModel, notifId);
        root._removeFromModel(root.historyModel, notifId);
        const live = root._liveNotifications[notifId];
        if (live) {
            live.dismiss();
            delete root._liveNotifications[notifId];
        }
    }

    function clearHistory() {
        for (let i = 0; i < root.historyModel.count; ++i) {
            const id = root.historyModel.get(i).notifId;
            if (root._liveNotifications[id])
                root._liveNotifications[id].dismiss();
        }
        root._liveNotifications = ({});
        root.popupModel.clear();
        root.historyModel.clear();
    }

    // Per-popup expiry check (respects expireTimeout and keeps critical/persistent toasts)
    Timer {
        interval: 250
        running: root.popupModel.count > 0
        repeat: true
        onTriggered: {
            const now = Date.now();
            for (let i = root.popupModel.count - 1; i >= 0; --i) {
                const item = root.popupModel.get(i);
                if (item.expiresAt > 0 && now >= item.expiresAt)
                    root.popupModel.remove(i);
            }
        }
    }
}
