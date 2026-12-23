pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import "../common"

Singleton {
    id: root

    // Popup visibility states
    readonly property bool controlCenterOpen: root.activeBarMenu === "controlcenter"
    property bool launcherOpen: false
    property bool settingsOpen: false
    property bool nightLightEnabled: false
    property bool keepAwakeEnabled: false
    property string activeBarMenu: "" // "" | "controlcenter" | "media" | "calendar" | "power" | "network" | "bluetooth" | "audio" | "battery" | "sysinfo" | "windows" | "clipboard" | "tools"
    property real mediaPillCenterX: -1
    property real clockPillCenterX: -1
    property real powerBtnCenterX: -1
    property real statusPillCenterX: -1
    property real activeWindowPillCenterX: -1
    property real barMenuAnchorX: -1
    property ShellScreen activeMenuScreen: null
    property ShellScreen activeLauncherScreen: null
    readonly property ShellScreen activeControlCenterScreen: root.controlCenterOpen ? root.activeMenuScreen : null

    // Remember the most recently active MPRIS player so pausing doesn't fall back to list[0]
    property MprisPlayer lastActivePlayer: null
    property string lastActiveIdentity: ""

    Instantiator {
        model: Mpris.players
        delegate: QtObject {
            required property MprisPlayer modelData
            function _markActive() {
                if (!modelData || !modelData.isPlaying)
                    return;
                if (modelData.dbusName && modelData.dbusName.indexOf("playerctld") !== -1)
                    return;
                root.lastActivePlayer = modelData;
                if (modelData.identity)
                    root.lastActiveIdentity = modelData.identity;
            }
            property Connections _conn: Connections {
                target: modelData
                function onIsPlayingChanged() { _markActive(); }
            }
            Component.onCompleted: _markActive()
        }
    }

    readonly property var mediaPlayers: {
        const list = Mpris.players.values;
        if (!list || list.length === 0)
            return [];
        const out = [];
        const seen = {};
        for (let i = 0; i < list.length; ++i) {
            const p = list[i];
            if (!p)
                continue;
            if (p.dbusName && p.dbusName.indexOf("playerctld") !== -1)
                continue;
            const key = p.dbusName || p.identity || ("player-" + i);
            if (seen[key] !== undefined) {
                if (p.isPlaying && !out[seen[key]].isPlaying)
                    out[seen[key]] = p;
                continue;
            }
            seen[key] = out.length;
            out.push(p);
        }
        return out;
    }

    readonly property MprisPlayer activeMediaPlayer: {
        const list = root.mediaPlayers;
        if (!list || list.length === 0)
            return null;
        if (root.lastActivePlayer) {
            for (let i = 0; i < list.length; ++i) {
                if (list[i] === root.lastActivePlayer)
                    return root.lastActivePlayer;
            }
        }
        if (root.lastActiveIdentity !== "") {
            for (let i = 0; i < list.length; ++i) {
                if (list[i] && list[i].identity === root.lastActiveIdentity)
                    return list[i];
            }
        }
        for (let i = 0; i < list.length; ++i) {
            if (list[i] && list[i].isPlaying)
                return list[i];
        }
        return list[0];
    }

    // OSD overlay state ("volume" | "brightness" | "")
    property string osdType: ""
    property real osdValue: 0.0
    property string osdIcon: "volume_up"
    property string osdLabel: ""
    property bool osdMuted: false
    property bool osdVisible: false

    function toggleLauncher(screen) {
        const targetScreen = screen || null;
        if (root.launcherOpen && (!targetScreen || root.activeLauncherScreen === targetScreen)) {
            root.launcherOpen = false;
        } else {
            root.activeBarMenu = "";
            root.activeLauncherScreen = targetScreen;
            root.launcherOpen = true;
        }
    }

    function toggleControlCenter(anchorX, screen) {
        root.toggleBarMenu("controlcenter", anchorX, screen);
    }

    function toggleBarMenu(name, anchorX, screen) {
        const targetScreen = screen || null;
        if (root.activeBarMenu === name && (!targetScreen || root.activeMenuScreen === targetScreen)) {
            root.activeBarMenu = "";
        } else {
            root.launcherOpen = false;
            const x = (typeof anchorX === "number" && anchorX >= 0) ? anchorX : -1;
            if (name === "controlcenter")
                root.statusPillCenterX = x;
            else if (name === "media")
                root.mediaPillCenterX = x;
            else if (name === "calendar")
                root.clockPillCenterX = x;
            else if (name === "power")
                root.powerBtnCenterX = x;
            else if (name === "windows")
                root.activeWindowPillCenterX = x;
            else
                root.barMenuAnchorX = x;
            root.activeMenuScreen = targetScreen;
            root.activeBarMenu = name;
        }
    }

    function toggleSettings() {
        root.settingsOpen = !root.settingsOpen;
    }

    function closeAllPopups() {
        root.activeBarMenu = "";
        root.launcherOpen = false;
    }

    function showOsd(type, value, icon, label, muted) {
        const num = (typeof value === "number" && Number.isFinite(value)) ? value : 0.0;
        root.osdType = type || "";
        root.osdValue = Math.max(0.0, Math.min(1.0, num));
        root.osdIcon = icon || "info";
        root.osdLabel = label || Math.round(root.osdValue * 100) + "%";
        root.osdMuted = Boolean(muted);
        root.osdVisible = true;
        osdHideTimer.restart();
    }

    Timer {
        id: osdHideTimer
        interval: ConfigService.osdTimeoutMs
        repeat: false
        onTriggered: root.osdVisible = false
    }
}
