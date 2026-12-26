pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import "../common"

Singleton {
    id: root

    readonly property bool dnd: ConfigService.dndEnabled

    onDndChanged: {
        if (root.dnd) {
            root.popupModel.clear();
            expireTimer.stop();
        }
    }

    // Active toast popups and persistent notification history
    property ListModel popupModel: ListModel {}
    property ListModel historyModel: ListModel {}

    // Keep reference to live Notification QObjects by ID for invoking actions/dismiss
    property var _liveNotifications: ({})
    property var _connectedObjects: []

    readonly property int unreadCount: historyModel.count

    function sanitizeBody(raw) {
        if (!raw)
            return "";
        const s = String(raw);
        // Escape everything first, then restore a strict subset of safe inline tags
        let out = s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
        out = out.replace(/&lt;(\/?)(b|i|u|br)\s*\/?&gt;/gi, "<$1$2>");
        out = out.replace(/&lt;a\s+href=(&quot;|"|')(https?:\/\/[^"'\s&<>]+)\1\s*&gt;/gi, '<a href="$2">');
        out = out.replace(/&lt;\/a&gt;/gi, "</a>");
        return out;
    }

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

    function _scheduleNextExpiry() {
        const now = Date.now();
        let minExpires = 0;
        for (let i = 0; i < root.popupModel.count; ++i) {
            const exp = root.popupModel.get(i).expiresAt;
            if (exp > 0 && (minExpires === 0 || exp < minExpires))
                minExpires = exp;
        }
        if (minExpires <= 0) {
            expireTimer.stop();
            return;
        }
        expireTimer.interval = Math.max(50, minExpires - now);
        expireTimer.restart();
    }

    function _untrackConnected(notification) {
        const idx = root._connectedObjects.indexOf(notification);
        if (idx !== -1)
            root._connectedObjects.splice(idx, 1);
    }

    function _trackNotification(notification, showPopup) {
        if (!notification)
            return;
        const alreadySameObj = root._liveNotifications[notification.id] === notification;
        notification.tracked = true;
        root._liveNotifications[notification.id] = notification;

        const nowMs = Date.now();
        const entry = root._makeEntry(notification, nowMs);

        // Skip transient notifications in persistent history per FreeDesktop spec
        if (!notification.transient) {
            root._removeFromModel(root.historyModel, notification.id);
            root.historyModel.insert(0, entry);
            while (root.historyModel.count > 30) {
                const evictedId = root.historyModel.get(root.historyModel.count - 1).notifId;
                root.historyModel.remove(root.historyModel.count - 1);
                root._removeFromModel(root.popupModel, evictedId);
                const liveEvicted = root._liveNotifications[evictedId];
                if (liveEvicted) {
                    liveEvicted.tracked = false;
                    root._untrackConnected(liveEvicted);
                    delete root._liveNotifications[evictedId];
                }
            }
        }

        if (showPopup && (!root.dnd || (ConfigService.criticalBypassDnd && notification.urgency === NotificationUrgency.Critical))) {
            root._removeFromModel(root.popupModel, notification.id);
            root.popupModel.insert(0, entry);
            while (root.popupModel.count > ConfigService.maxNotificationPopups) {
                root.popupModel.remove(root.popupModel.count - 1);
            }
            root._scheduleNextExpiry();
        }

        if (!alreadySameObj && root._connectedObjects.indexOf(notification) === -1) {
            root._connectedObjects.push(notification);
            notification.closed.connect(reason => {
                root._untrackConnected(notification);
                if (root._liveNotifications[notification.id] !== notification)
                    return;
                root.removePopupById(notification.id);
                if (reason === NotificationCloseReason.CloseRequested || reason === NotificationCloseReason.Dismissed)
                    root._removeFromModel(root.historyModel, notification.id);
                delete root._liveNotifications[notification.id];
            });
        }
    }

    function _syncTracked() {
        const tracked = server.trackedNotifications ? server.trackedNotifications.values : [];
        for (let i = 0; i < tracked.length; ++i) {
            const n = tracked[i];
            if (n && root._liveNotifications[n.id] !== n)
                root._trackNotification(n, false);
        }
    }

    Component.onCompleted: root._syncTracked()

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
        onTrackedNotificationsChanged: root._syncTracked()
    }

    function toggleDnd() {
        ConfigService.setSetting("dndEnabled", !root.dnd);
    }

    function removePopupById(notifId) {
        root._removeFromModel(root.popupModel, notifId);
        root._scheduleNextExpiry();
    }

    function dismissNotification(notifId) {
        root._removeFromModel(root.popupModel, notifId);
        root._removeFromModel(root.historyModel, notifId);
        const live = root._liveNotifications[notifId];
        if (live) {
            live.dismiss();
            root._untrackConnected(live);
            delete root._liveNotifications[notifId];
        }
        root._scheduleNextExpiry();
    }

    function clearHistory() {
        const liveList = Object.values(root._liveNotifications);
        root._liveNotifications = ({});
        root._connectedObjects = [];
        for (let i = 0; i < liveList.length; ++i) {
            if (liveList[i])
                liveList[i].dismiss();
        }
        root.popupModel.clear();
        root.historyModel.clear();
        expireTimer.stop();
    }

    // One-shot timer scheduled to the earliest expiring popup
    Timer {
        id: expireTimer
        repeat: false
        onTriggered: {
            const now = Date.now();
            for (let i = root.popupModel.count - 1; i >= 0; --i) {
                const item = root.popupModel.get(i);
                if (item.expiresAt > 0 && now >= item.expiresAt) {
                    root.popupModel.remove(i);
                    const live = root._liveNotifications[item.notifId];
                    if (live && live.transient) {
                        live.tracked = false;
                        root._untrackConnected(live);
                        delete root._liveNotifications[item.notifId];
                    }
                }
            }
            root._scheduleNextExpiry();
        }
    }
}
