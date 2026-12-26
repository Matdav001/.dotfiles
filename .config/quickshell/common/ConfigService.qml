pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string configDir: {
        const xdg = Quickshell.env("XDG_CONFIG_HOME");
        if (xdg)
            return xdg + "/quickshell";
        const home = Quickshell.env("HOME");
        return home ? (home + "/.config/quickshell") : "";
    }
    readonly property string configPath: configDir !== "" ? (configDir + "/config.json") : ""

    // =========================================================================
    // PERSISTENT SHELL & GREETER SETTINGS
    // =========================================================================

    readonly property var availableBarModules: [
        { id: "launcher", label: "App Launcher", icon: "apps", description: "Rofi-style application launcher, calculator, and runner" },
        { id: "workspaces", label: "Workspaces", icon: "grid_view", description: "Hyprland workspace indicators and switcher" },
        { id: "activeWindow", label: "Active Window", icon: "web_asset", description: "Current focused window icon, submap, and title" },
        { id: "media", label: "Media Player", icon: "music_note", description: "MPRIS track info and inline playback controls" },
        { id: "clock", label: "Clock & Date", icon: "schedule", description: "Date and tabular time with calendar submenu" },
        { id: "systemTray", label: "System Tray", icon: "widgets", description: "Background app tray icons and menus" },
        { id: "quickButtons", label: "Quick Buttons", icon: "bolt", description: "DND, theme toggle, settings, and power menu" },
        { id: "status", label: "Status Controls", icon: "tune", description: "Notifications, network, bluetooth, volume, and battery" },
        { id: "menuButton", label: "Control Center Menu", icon: "arch", description: "Arch icon button to open the Control Center" }
    ]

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

    // Appearance
    property string themeMode: _defaults.themeMode                 // "dark" | "light"
    property string matugenPath: _defaults.matugenPath             // "" = default ~/.cache/matugen/colors.json
    property string greeterWallpaper: _defaults.greeterWallpaper   // "" = ambient gradient only
    property string fontFamilySans: _defaults.fontFamilySans
    property string fontFamilyMono: _defaults.fontFamilyMono

    // Motion
    property bool motionEnabled: _defaults.motionEnabled
    property string motionScheme: _defaults.motionScheme           // "expressive" | "standard"

    // Top Bar
    property int barHeight: _defaults.barHeight
    property int barMarginTop: _defaults.barMarginTop
    property int barMarginHorizontal: _defaults.barMarginHorizontal
    property int pillHeight: _defaults.pillHeight
    property int workspaceCount: _defaults.workspaceCount
    property var barModules: _cloneBarModules(_defaults.barModules)

    // Clock & Status
    property bool clockShowSeconds: _defaults.clockShowSeconds
    property bool clockUse24Hour: _defaults.clockUse24Hour
    property bool showUnreadBadge: _defaults.showUnreadBadge
    property bool showBatteryPercent: _defaults.showBatteryPercent
    property int osdTimeoutMs: _defaults.osdTimeoutMs
    property string osdPosition: _defaults.osdPosition             // "bottom" | "top" | "top-right"
    property int osdMargin: _defaults.osdMargin

    // Notifications
    property bool dndEnabled: _defaults.dndEnabled
    property int maxNotificationPopups: _defaults.maxNotificationPopups
    property int notificationTimeoutMs: _defaults.notificationTimeoutMs
    property bool criticalBypassDnd: _defaults.criticalBypassDnd

    property bool _dirty: false
    property string _lastSerialized: ""

    FileView {
        id: configFile
        path: root.configPath
        atomicWrites: true
        watchChanges: root.configPath !== ""
        printErrors: false

        onFileChanged: reload()
        onLoaded: {
            const content = text();
            if (root._dirty || saveTimer.running || content === root._lastSerialized)
                return;
            root._applyJson(content);
        }
        onLoadFailed: error => {
            if (root.configPath === "")
                return;
            if (error === FileViewError.FileNotFound)
                root.saveNow();
            else
                console.warn("[ConfigService] Failed to load config.json:", error);
        }
    }

    function _hasOwn(obj, key) {
        return obj !== null && obj !== undefined && Object.prototype.hasOwnProperty.call(obj, key);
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

    function _isValidModuleId(moduleId) {
        if (typeof moduleId !== "string")
            return false;
        for (let i = 0; i < root.availableBarModules.length; ++i) {
            if (root.availableBarModules[i].id === moduleId)
                return true;
        }
        return false;
    }

    function _sanitizeInt(val, minVal, maxVal, fallback) {
        if (typeof val !== "number" || !Number.isFinite(val))
            return fallback;
        return Math.max(minVal, Math.min(maxVal, Math.round(val)));
    }

    function _sanitizeSetting(key, val, effectiveBarHeight) {
        switch (key) {
        case "themeMode":
            return (val === "dark" || val === "light") ? val : root.themeMode;
        case "matugenPath":
        case "greeterWallpaper":
            return typeof val === "string" ? val : root[key];
        case "fontFamilySans":
        case "fontFamilyMono":
            return (typeof val === "string" && val.trim() !== "") ? val.trim() : root[key];
        case "motionEnabled":
        case "clockShowSeconds":
        case "clockUse24Hour":
        case "showUnreadBadge":
        case "showBatteryPercent":
        case "dndEnabled":
        case "criticalBypassDnd":
            return typeof val === "boolean" ? val : root[key];
        case "motionScheme":
            return (val === "expressive" || val === "standard") ? val : root.motionScheme;
        case "osdPosition":
            return (val === "bottom" || val === "top" || val === "top-right") ? val : root.osdPosition;
        case "barHeight":
            return root._sanitizeInt(val, 30, 60, root.barHeight);
        case "pillHeight": {
            const maxPill = Math.min(44, effectiveBarHeight);
            return root._sanitizeInt(val, 24, maxPill, Math.min(root.pillHeight, maxPill));
        }
        case "barMarginTop":
            return root._sanitizeInt(val, 0, 24, root.barMarginTop);
        case "barMarginHorizontal":
            return root._sanitizeInt(val, 0, 32, root.barMarginHorizontal);
        case "workspaceCount":
            return root._sanitizeInt(val, 3, 12, root.workspaceCount);
        case "osdTimeoutMs":
            return root._sanitizeInt(val, 500, 6000, root.osdTimeoutMs);
        case "osdMargin":
            return root._sanitizeInt(val, 4, 64, root.osdMargin);
        case "maxNotificationPopups":
            return root._sanitizeInt(val, 1, 8, root.maxNotificationPopups);
        case "notificationTimeoutMs":
            return root._sanitizeInt(val, 1000, 15000, root.notificationTimeoutMs);
        case "barModules":
            if (val && typeof val === "object" && !Array.isArray(val))
                return root._sanitizeBarModules(val);
            return root._cloneBarModules(root.barModules);
        default:
            return val;
        }
    }

    function _applyJson(raw) {
        if (!raw || raw.trim() === "")
            return;
        try {
            const parsed = JSON.parse(raw);
            if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
                console.warn("[ConfigService] Ignoring non-object config.json root");
                return;
            }

            if (root._hasOwn(parsed, "barHeight"))
                root.barHeight = root._sanitizeSetting("barHeight", parsed.barHeight, root.barHeight);
            if (root._hasOwn(parsed, "pillHeight"))
                root.pillHeight = root._sanitizeSetting("pillHeight", parsed.pillHeight, root.barHeight);
            else if (root.pillHeight > Math.min(44, root.barHeight))
                root.pillHeight = Math.min(44, root.barHeight);

            const simpleKeys = [
                "themeMode", "matugenPath", "greeterWallpaper", "fontFamilySans", "fontFamilyMono",
                "motionEnabled", "motionScheme",
                "barMarginTop", "barMarginHorizontal", "workspaceCount",
                "clockShowSeconds", "clockUse24Hour", "showUnreadBadge", "showBatteryPercent",
                "osdTimeoutMs", "osdPosition", "osdMargin",
                "dndEnabled", "maxNotificationPopups", "notificationTimeoutMs", "criticalBypassDnd"
            ];
            for (let i = 0; i < simpleKeys.length; ++i) {
                const k = simpleKeys[i];
                if (root._hasOwn(parsed, k))
                    root[k] = root._sanitizeSetting(k, parsed[k], root.barHeight);
            }

            if (root._hasOwn(parsed, "barModules") && parsed.barModules && typeof parsed.barModules === "object" && !Array.isArray(parsed.barModules)) {
                const sanitized = root._sanitizeBarModules(parsed.barModules);
                if (!root._barModulesEqual(sanitized, root.barModules))
                    root.barModules = sanitized;
            } else if (!root._hasOwn(parsed, "barModules")) {
                const migrated = root._cloneBarModules(root._defaults.barModules);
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
            root._lastSerialized = root._serialize();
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
        const seen = {};
        const out = { left: [], center: [], right: [] };
        const sections = ["left", "center", "right"];
        for (let s = 0; s < sections.length; ++s) {
            const sec = sections[s];
            const list = Array.isArray(raw[sec]) ? raw[sec] : [];
            for (let i = 0; i < list.length; ++i) {
                const id = list[i];
                if (root._isValidModuleId(id) && !seen[id]) {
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

    function _scheduleSave() {
        if (root.configPath === "")
            return;
        root._dirty = true;
        saveTimer.restart();
    }

    function setModuleSection(moduleId, targetSection) {
        if (!root._isValidModuleId(moduleId)) {
            console.warn("[ConfigService] Ignoring unknown bar module id:", moduleId);
            return;
        }
        if (targetSection !== "" && targetSection !== "left" && targetSection !== "center" && targetSection !== "right") {
            console.warn("[ConfigService] Ignoring invalid bar section:", targetSection);
            return;
        }
        if (root.moduleSection(moduleId) === targetSection)
            return;

        const next = root._cloneBarModules(root.barModules);
        const sections = ["left", "center", "right"];
        for (let s = 0; s < sections.length; ++s) {
            const sec = sections[s];
            next[sec] = next[sec].filter(id => id !== moduleId);
        }
        if (targetSection !== "")
            next[targetSection].push(moduleId);
        root.barModules = next;
        root._scheduleSave();
    }

    function moveModule(moduleId, delta) {
        const step = Math.trunc(delta);
        if (!Number.isFinite(step) || step === 0)
            return;
        const info = root.moduleIndex(moduleId);
        if (info.section === "" || info.index === -1)
            return;
        const next = root._cloneBarModules(root.barModules);
        const arr = next[info.section];
        const targetIdx = info.index + step;
        if (targetIdx < 0 || targetIdx >= arr.length)
            return;
        const tmp = arr[targetIdx];
        arr[targetIdx] = arr[info.index];
        arr[info.index] = tmp;
        root.barModules = next;
        root._scheduleSave();
    }

    function resetBarModules() {
        root.barModules = root._cloneBarModules(root._defaults.barModules);
        root._scheduleSave();
    }

    function setSetting(key, value) {
        if (typeof key !== "string" || !root._hasOwn(root._defaults, key)) {
            console.warn("[ConfigService] Ignoring unknown setting key:", key);
            return;
        }
        let changed = false;
        let nextVal = root._sanitizeSetting(key, value, root.barHeight);
        if (key === "barHeight") {
            const maxPill = Math.min(44, nextVal);
            if (root.pillHeight > maxPill) {
                root.pillHeight = maxPill;
                changed = true;
            }
        }
        if (key === "barModules") {
            if (!root._barModulesEqual(root.barModules, nextVal)) {
                root.barModules = nextVal;
                changed = true;
            }
        } else if (root[key] !== nextVal) {
            root[key] = nextVal;
            changed = true;
        }
        if (changed)
            root._scheduleSave();
    }

    function resetDefaults() {
        saveTimer.stop();
        const d = root._defaults;
        for (const k in d) {
            if (!root._hasOwn(d, k))
                continue;
            if (k === "barModules")
                root.barModules = root._cloneBarModules(d[k]);
            else
                root[k] = d[k];
        }
        root.saveNow();
    }

    function saveNow() {
        if (root.configPath === "")
            return;
        const serialized = root._serialize();
        root._lastSerialized = serialized;
        root._dirty = false;
        configFile.setText(serialized);
    }

    function flushSync() {
        if (root.configPath === "")
            return;
        saveTimer.stop();
        if (root._dirty)
            root.saveNow();
        configFile.waitForJob();
    }

    Timer {
        id: saveTimer
        interval: 150
        repeat: false
        onTriggered: root.saveNow()
    }
}
