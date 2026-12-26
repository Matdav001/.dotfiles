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
    property string _device: ""
    property int _writeSeq: 0

    readonly property string brightnessIcon: {
        if (root.percentage < 30)
            return "brightness_low";
        if (root.percentage < 70)
            return "brightness_medium";
        return "brightness_high";
    }

    Component.onCompleted: refresh()

    Connections {
        target: ShellState
        function onControlCenterOpenChanged() {
            if (ShellState.controlCenterOpen)
                root.refresh();
        }
    }

    function refresh() {
        if (!queryProc.running && !setProc.running && root._pendingPct < 0)
            queryProc.running = true;
    }

    function _applyPct(pct) {
        if (setProc.running) {
            root._pendingPct = pct;
            return;
        }
        const args = ["brightnessctl"];
        if (root._device !== "") {
            args.push("-d");
            args.push(root._device);
        } else {
            args.push("-c");
            args.push("backlight");
        }
        args.push("-q");
        args.push("set");
        args.push(pct + "%");
        setProc.command = args;
        setProc.running = true;
    }

    function setBrightness(newValue, triggerOsd = true) {
        if (!root.available || !Number.isFinite(newValue))
            return;
        const clamped = Math.max(0.05, Math.min(1.0, Math.round(newValue * 100) / 100));
        root._writeSeq += 1;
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
        if (!Number.isFinite(delta))
            return;
        const snapped = Math.round((root.brightness + delta) * 20) / 20;
        setBrightness(snapped, triggerOsd);
    }

    Process {
        id: queryProc
        command: ["brightnessctl", "-c", "backlight", "-m"]
        property bool foundBacklight: false
        property int startSeq: 0
        onStarted: {
            foundBacklight = false;
            startSeq = root._writeSeq;
        }
        stdout: SplitParser {
            onRead: line => {
                if (queryProc.foundBacklight)
                    return;
                // Format: device,class,current,percentage%,max
                const parts = line.trim().split(",");
                if (parts.length >= 4 && parts[1] === "backlight") {
                    const pctStr = parts[3].replace("%", "");
                    const pct = parseFloat(pctStr);
                    if (Number.isFinite(pct)) {
                        queryProc.foundBacklight = true;
                        root._device = parts[0];
                        root.available = true;
                        if (queryProc.startSeq === root._writeSeq && !setProc.running && root._pendingPct < 0)
                            root.brightness = Math.max(0.0, Math.min(1.0, pct / 100.0));
                    }
                }
            }
        }
        onExited: code => {
            if (code !== 0 || !foundBacklight)
                root.available = false;
        }
    }

    Process {
        id: setProc
        onExited: code => {
            if (root._pendingPct >= 0) {
                const next = root._pendingPct;
                root._pendingPct = -1;
                root._applyPct(next);
            } else if (code !== 0) {
                root.refresh();
            }
        }
    }

    Timer {
        interval: 15000
        running: root.available && ShellState.controlCenterOpen
        repeat: true
        onTriggered: root.refresh()
    }
}
