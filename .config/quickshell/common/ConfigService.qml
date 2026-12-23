pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/quickshell"
    readonly property string configPath: configDir + "/config.json"

    // =========================================================================
    // PERSISTENT SHELL & GREETER SETTINGS
    // =========================================================================

    // Appearance
    property string themeMode: "dark"              // "dark" | "light"
    property string matugenPath: ""                // "" = default ~/.cache/matugen/colors.json
    property string greeterWallpaper: ""           // "" = ambient gradient only
    property string fontFamilySans: "Adwaita Sans"
    property string fontFamilyMono: "JetBrainsMono Nerd Font"

    // Motion
    property bool motionEnabled: true
    property string motionScheme: "expressive"     // "expressive" | "standard"

    // Top Bar
    property int barHeight: 40
    property int barMarginTop: 6
    property int barMarginHorizontal: 10
    property int pillHeight: 32
    property int workspaceCount: 7
    property var barModules: ({
        left: ["workspaces", "activeWindow", "media"],
        center: ["clock"],
        right: ["systemTray", "status", "menuButton"]
    })

    readonly property var availableBarModules: [
        { id: "launcher", label: "App Launcher", icon: "apps", description: "Rofi-style application launcher, calculator, and runner" },
        { id: "workspaces", label: "Workspaces", icon: "grid_view", description: "Hyprland workspace indicators and switcher" },
        { id: "activeWindow", label: "Active Window", icon: "web_asset", description: "Current focused window icon, submap, and title" },
        { id: "media", label: "Media Player", icon: "music_note", description: "MPRIS track info and inline playback controls" },
        { id: "clock", label: "Clock & Date", icon: "schedule", description: "Date and tabular time with calendar submenu" },
        { id: "systemTray", label: "System Tray", icon: "apps", description: "Background app tray icons and menus" },
        { id: "quickButtons", label: "Quick Buttons", icon: "bolt", description: "DND, theme toggle, settings, and power menu" },
        { id: "status", label: "Status Controls", icon: "tune", description: "Notifications, network, bluetooth, volume, and battery" },
        { id: "menuButton", label: "Control Center Menu", icon: "arch", description: "Arch icon button to open the Control Center" }
    ]

    readonly property var _defaultBarModules: ({
        left: ["workspaces", "activeWindow", "media"],
        center: ["clock"],
        right: ["systemTray", "status", "menuButton"]
    })

    // Clock & Status
    property bool clockShowSeconds: false
    property bool clockUse24Hour: true
    property bool showUnreadBadge: true
    property bool showBatteryPercent: true
    property int osdTimeoutMs: 1800
    property string osdPosition: "bottom"          // "bottom" | "top" | "top-right"
    property int osdMargin: 24

    // Notifications
    property bool dndEnabled: false
    property int maxNotificationPopups: 4
    property int notificationTimeoutMs: 4500
    property bool criticalBypassDnd: true

    property bool _savePending: false

    readonly property var _defaults: ({
        themeMode: "dark",
        matugenPath: "",
        greeterWallpaper: "",
        fontFamilySans: "Adwaita Sans",
        fontFamilyMono: "JetBrainsMono Nerd Font",
        motionEnabled: true,
        motionScheme: "expressive",
        barHeight: 40,
        barMarginTop: 6,
        barMarginHorizontal: 10,
        pillHeight: 32,
        workspaceCount: 7,
        barModules: ({
            left: ["workspaces", "activeWindow", "media"],
            center: ["clock"],
            right: ["systemTray", "status", "menuButton"]
        }),
        clockShowSeconds: false,
        clockUse24Hour: true,
        showUnreadBadge: true,
        showBatteryPercent: true,
        osdTimeoutMs: 1800,
        osdPosition: "bottom",
        osdMargin: 24,
        dndEnabled: false,
        maxNotificationPopups: 4,
        notificationTimeoutMs: 4500,
        criticalBypassDnd: true
    })

    FileView {
        id: configFile
        path: root.configPath
        watchChanges: true
        printErrors: false

        onFileChanged: reload()
        onLoaded: root._applyJson(text())
        onLoadFailed: error => {
            // Create default config file on first run only if missing
            if (error === FileViewError.FileNotFound)
                root.saveNow();
            else
                console.warn("[ConfigService] Failed to load config.json:", error);
        }
    }

    function _barModulesEqual(a, b) {
        if (!a || !b)
            return false;
        const sections = ["left", "center", "right"];
        for (let s = 0; s < sections.length; ++s) {
            const sec = sections[s];
            const la = Array.isArray(a[sec]) ? a[sec] : [];
            const lb = Array.isArray(b[sec]) ? b[sec] : [];
            if (la.length !== lb.length)
                return false;
            for (let i = 0; i < la.length; ++i) {
                if (la[i] !== lb[i])
                    return false;
            }
        }
        return true;
    }

    function _applyJson(raw) {
        if (!raw || raw.trim() === "")
            return;
        try {
            const parsed = JSON.parse(raw);
            if (typeof parsed.themeMode === "string" && (parsed.themeMode === "dark" || parsed.themeMode === "light"))
                root.themeMode = parsed.themeMode;
            if (typeof parsed.matugenPath === "string")
                root.matugenPath = parsed.matugenPath;
            if (typeof parsed.greeterWallpaper === "string")
                root.greeterWallpaper = parsed.greeterWallpaper;
            if (typeof parsed.fontFamilySans === "string" && parsed.fontFamilySans.trim() !== "")
                root.fontFamilySans = parsed.fontFamilySans;
            if (typeof parsed.fontFamilyMono === "string" && parsed.fontFamilyMono.trim() !== "")
                root.fontFamilyMono = parsed.fontFamilyMono;

            if (typeof parsed.motionEnabled === "boolean")
                root.motionEnabled = parsed.motionEnabled;
            if (typeof parsed.motionScheme === "string" && (parsed.motionScheme === "expressive" || parsed.motionScheme === "standard"))
                root.motionScheme = parsed.motionScheme;

            if (typeof parsed.barHeight === "number")
                root.barHeight = Math.max(30, Math.min(60, Math.round(parsed.barHeight)));
            if (typeof parsed.barMarginTop === "number")
                root.barMarginTop = Math.max(0, Math.min(24, Math.round(parsed.barMarginTop)));
            if (typeof parsed.barMarginHorizontal === "number")
                root.barMarginHorizontal = Math.max(0, Math.min(32, Math.round(parsed.barMarginHorizontal)));
            if (typeof parsed.pillHeight === "number")
                root.pillHeight = Math.max(24, Math.min(root.barHeight, Math.min(48, Math.round(parsed.pillHeight))));
            if (typeof parsed.workspaceCount === "number")
                root.workspaceCount = Math.max(1, Math.min(12, Math.round(parsed.workspaceCount)));
            if (parsed.barModules && typeof parsed.barModules === "object") {
                const sanitized = root._sanitizeBarModules(parsed.barModules);
                if (!root._barModulesEqual(sanitized, root.barModules))
                    root.barModules = sanitized;
            } else {
                const migrated = root._cloneBarModules(root._defaultBarModules);
                const hidden = {};
                if (parsed.showActiveWindow === false)
                    hidden["activeWindow"] = true;
                if (parsed.showSystemTray === false)
                    hidden["systemTray"] = true;
                if (parsed.showMediaPill === false)
                    hidden["media"] = true;
                if (parsed.showQuickButtons === false)
                    hidden["quickButtons"] = true;
                migrated.left = migrated.left.filter(id => !hidden[id]);
                migrated.center = migrated.center.filter(id => !hidden[id]);
                migrated.right = migrated.right.filter(id => !hidden[id]);
                if (!root._barModulesEqual(migrated, root.barModules))
                    root.barModules = migrated;
            }

            if (typeof parsed.clockShowSeconds === "boolean")
                root.clockShowSeconds = parsed.clockShowSeconds;
            if (typeof parsed.clockUse24Hour === "boolean")
                root.clockUse24Hour = parsed.clockUse24Hour;
            if (typeof parsed.showUnreadBadge === "boolean")
                root.showUnreadBadge = parsed.showUnreadBadge;
            if (typeof parsed.showBatteryPercent === "boolean")
                root.showBatteryPercent = parsed.showBatteryPercent;
            if (typeof parsed.osdTimeoutMs === "number")
                root.osdTimeoutMs = Math.max(600, Math.min(5000, Math.round(parsed.osdTimeoutMs)));
            if (typeof parsed.osdPosition === "string" && (parsed.osdPosition === "bottom" || parsed.osdPosition === "top" || parsed.osdPosition === "top-right"))
                root.osdPosition = parsed.osdPosition;
            if (typeof parsed.osdMargin === "number")
                root.osdMargin = Math.max(4, Math.min(120, Math.round(parsed.osdMargin)));
            if (typeof parsed.dndEnabled === "boolean")
                root.dndEnabled = parsed.dndEnabled;
            if (typeof parsed.maxNotificationPopups === "number")
                root.maxNotificationPopups = Math.max(1, Math.min(8, Math.round(parsed.maxNotificationPopups)));
            if (typeof parsed.notificationTimeoutMs === "number")
                root.notificationTimeoutMs = Math.max(1500, Math.min(15000, Math.round(parsed.notificationTimeoutMs)));
            if (typeof parsed.criticalBypassDnd === "boolean")
                root.criticalBypassDnd = parsed.criticalBypassDnd;
        } catch (e) {
            console.warn("[ConfigService] Failed to parse config.json:", e);
        }
    }

    function _serialize() {
        return JSON.stringify({
            themeMode: root.themeMode,
            matugenPath: root.matugenPath,
            greeterWallpaper: root.greeterWallpaper,
            fontFamilySans: root.fontFamilySans,
            fontFamilyMono: root.fontFamilyMono,
            motionEnabled: root.motionEnabled,
            motionScheme: root.motionScheme,
            barHeight: root.barHeight,
            barMarginTop: root.barMarginTop,
            barMarginHorizontal: root.barMarginHorizontal,
            pillHeight: root.pillHeight,
            workspaceCount: root.workspaceCount,
            barModules: root.barModules,
            clockShowSeconds: root.clockShowSeconds,
            clockUse24Hour: root.clockUse24Hour,
            showUnreadBadge: root.showUnreadBadge,
            showBatteryPercent: root.showBatteryPercent,
            osdTimeoutMs: root.osdTimeoutMs,
            osdPosition: root.osdPosition,
            osdMargin: root.osdMargin,
            dndEnabled: root.dndEnabled,
            maxNotificationPopups: root.maxNotificationPopups,
            notificationTimeoutMs: root.notificationTimeoutMs,
            criticalBypassDnd: root.criticalBypassDnd
        }, null, 2) + "\n";
    }

    function _cloneBarModules(src) {
        const s = src || {};
        return {
            left: Array.isArray(s.left) ? s.left.slice() : [],
            center: Array.isArray(s.center) ? s.center.slice() : [],
            right: Array.isArray(s.right) ? s.right.slice() : []
        };
    }

    function _sanitizeBarModules(raw) {
        const validIds = {};
        for (let i = 0; i < root.availableBarModules.length; ++i)
            validIds[root.availableBarModules[i].id] = true;

        const seen = {};
        const out = { left: [], center: [], right: [] };
        const sections = ["left", "center", "right"];
        for (let s = 0; s < sections.length; ++s) {
            const sec = sections[s];
            const list = Array.isArray(raw[sec]) ? raw[sec] : [];
            for (let i = 0; i < list.length; ++i) {
                const id = list[i];
                if (typeof id === "string" && validIds[id] && !seen[id]) {
                    seen[id] = true;
                    out[sec].push(id);
                }
            }
        }
        return out;
    }

    function moduleSection(moduleId) {
        const m = root.barModules || {};
        const sections = ["left", "center", "right"];
        for (let s = 0; s < sections.length; ++s) {
            const sec = sections[s];
            const list = m[sec];
            if (Array.isArray(list) && list.indexOf(moduleId) !== -1)
                return sec;
        }
        return "";
    }

    function moduleIndex(moduleId) {
        const m = root.barModules || {};
        const sections = ["left", "center", "right"];
        for (let s = 0; s < sections.length; ++s) {
            const sec = sections[s];
            const list = m[sec];
            if (Array.isArray(list)) {
                const idx = list.indexOf(moduleId);
                if (idx !== -1)
                    return { section: sec, index: idx };
            }
        }
        return { section: "", index: -1 };
    }

    function setModuleSection(moduleId, targetSection) {
        const next = root._cloneBarModules(root.barModules);
        const sections = ["left", "center", "right"];
        for (let s = 0; s < sections.length; ++s) {
            const sec = sections[s];
            next[sec] = next[sec].filter(id => id !== moduleId);
        }
        if (targetSection === "left" || targetSection === "center" || targetSection === "right")
            next[targetSection].push(moduleId);
        root.barModules = next;
        saveTimer.restart();
    }

    function moveModule(moduleId, delta) {
        const info = root.moduleIndex(moduleId);
        if (info.section === "" || info.index === -1)
            return;
        const next = root._cloneBarModules(root.barModules);
        const arr = next[info.section];
        const targetIdx = info.index + delta;
        if (targetIdx < 0 || targetIdx >= arr.length)
            return;
        const tmp = arr[targetIdx];
        arr[targetIdx] = arr[info.index];
        arr[info.index] = tmp;
        root.barModules = next;
        saveTimer.restart();
    }

    function resetBarModules() {
        root.barModules = root._cloneBarModules(root._defaultBarModules);
        saveTimer.restart();
    }

    function setSetting(key, value) {
        if (typeof key !== "string" || !(key in root._defaults)) {
            console.warn("[ConfigService] Ignoring unknown setting key:", key);
            return;
        }
        let nextVal = value;
        if (key === "barHeight" && typeof nextVal === "number") {
            nextVal = Math.max(30, Math.min(60, Math.round(nextVal)));
            if (root.pillHeight > nextVal)
                root.pillHeight = nextVal;
        } else if (key === "pillHeight" && typeof nextVal === "number") {
            nextVal = Math.max(24, Math.min(root.barHeight, Math.min(48, Math.round(nextVal))));
        }
        if (root[key] === nextVal)
            return;
        root[key] = nextVal;
        saveTimer.restart();
    }

    function resetDefaults() {
        const d = root._defaults;
        for (const k in d) {
            if (k === "barModules")
                root.barModules = root._cloneBarModules(d[k]);
            else
                root[k] = d[k];
        }
        root.saveNow();
    }

    function saveNow() {
        if (writeProc.running) {
            root._savePending = true;
            return;
        }
        writeProc.command = [
            "sh", "-c",
            "mkdir -p \"$(dirname \"$1\")\" && tmp=\"$1.$$.tmp\" && printf '%s' \"$2\" > \"$tmp\" && mv -f \"$tmp\" \"$1\"",
            "_",
            root.configPath,
            root._serialize()
        ];
        writeProc.running = true;
    }

    Timer {
        id: saveTimer
        interval: 150
        repeat: false
        onTriggered: root.saveNow()
    }

    Process {
        id: writeProc
        onExited: code => {
            if (code !== 0)
                console.warn("[ConfigService] Failed to write config.json, exit code:", code);
            if (root._savePending) {
                root._savePending = false;
                root.saveNow();
            }
        }
    }
}
