pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool available: false
    property real brightness: 0.75   // Normalized 0.0 .. 1.0
    readonly property int percentage: Math.round(root.brightness * 100)

    property int _pendingPct: -1
    property bool _probed: false

    readonly property string brightnessIcon: {
        if (root.percentage < 30)
            return "brightness_low";
        if (root.percentage < 70)
            return "brightness_medium";
        return "brightness_high";
    }

    Component.onCompleted: queryProc.running = true

    function _applyPct(pct) {
        if (setProc.running) {
            root._pendingPct = pct;
            return;
        }
        setProc.command = ["brightnessctl", "-c", "backlight", "-q", "set", pct + "%"];
        setProc.running = true;
    }

    function setBrightness(newValue, triggerOsd = true) {
        if (!root.available)
            return;
        const clamped = Math.max(0.05, Math.min(1.0, Math.round(newValue * 20) / 20));
        root.brightness = clamped;
        const pct = Math.round(clamped * 100);
        root._applyPct(pct);

        if (triggerOsd) {
            ShellState.showOsd(
                "brightness",
                clamped,
                root.brightnessIcon,
                pct + "%",
                false
            );
        }
    }

    function adjustBrightness(delta, triggerOsd = true) {
        setBrightness(root.brightness + delta, triggerOsd);
    }

    Process {
        id: queryProc
        command: ["sh", "-c", "command -v brightnessctl >/dev/null 2>&1 && brightnessctl -c backlight -m 2>/dev/null || true"]
        property bool foundBacklight: false
        onStarted: foundBacklight = false
        stdout: SplitParser {
            onRead: line => {
                // Format: device,class,current,percentage%,max
                const parts = line.trim().split(",");
                if (parts.length >= 4 && parts[1] === "backlight") {
                    const pctStr = parts[3].replace("%", "");
                    const pct = parseFloat(pctStr);
                    if (Number.isFinite(pct)) {
                        queryProc.foundBacklight = true;
                        root.available = true;
                        if (!setProc.running && root._pendingPct < 0)
                            root.brightness = Math.max(0.0, Math.min(1.0, pct / 100.0));
                    }
                }
            }
        }
        onExited: {
            root._probed = true;
            if (!foundBacklight)
                root.available = false;
        }
    }

    Process {
        id: setProc
        onExited: {
            if (root._pendingPct >= 0) {
                const next = root._pendingPct;
                root._pendingPct = -1;
                root._applyPct(next);
            }
        }
    }

    Timer {
        interval: 15000
        running: root.available
        repeat: true
        onTriggered: {
            if (!queryProc.running && !setProc.running && root._pendingPct < 0)
                queryProc.running = true;
        }
    }
}
