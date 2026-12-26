pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth

Singleton {
    id: root

    property bool wifiEnabled: true
    property bool wifiConnected: false
    property string wifiSsid: "Disconnected"
    property string wifiDeviceName: ""
    property int wifiStrength: 0
    property bool ethernetConnected: false
    property string ipAddress: ""

    // Native Quickshell.Bluetooth reactive state (zero subprocess polling)
    readonly property BluetoothAdapter btAdapter: Bluetooth.defaultAdapter
    readonly property bool btAvailable: root.btAdapter !== null
    readonly property bool btEnabled: root.btAdapter ? root.btAdapter.enabled : false
    readonly property bool btBusy: root.btAdapter !== null && (
        root.btAdapter.state === BluetoothAdapterState.Enabling
        || root.btAdapter.state === BluetoothAdapterState.Disabling
    )
    readonly property bool btBlocked: root.btAdapter !== null
        && root.btAdapter.state === BluetoothAdapterState.Blocked

    readonly property var _btConnectedDevices: {
        const list = (root.btAdapter && root.btAdapter.devices) ? root.btAdapter.devices.values : [];
        const out = [];
        for (let i = 0; i < list.length; ++i) {
            if (list[i] && list[i].connected)
                out.push(list[i]);
        }
        return out;
    }

    readonly property int btConnectedCount: root._btConnectedDevices.length

    readonly property string networkIcon: {
        if (root.ethernetConnected)
            return "lan";
        if (!root.wifiEnabled)
            return "wifi_off";
        if (!root.wifiConnected)
            return "wifi_find";
        if (root.wifiStrength >= 75)
            return "network_wifi";
        if (root.wifiStrength >= 50)
            return "network_wifi_3_bar";
        if (root.wifiStrength >= 25)
            return "network_wifi_2_bar";
        return "network_wifi_1_bar";
    }

    readonly property string bluetoothIcon: {
        if (!root.btEnabled)
            return "bluetooth_disabled";
        if (root.btConnectedCount > 0)
            return "bluetooth_connected";
        return "bluetooth";
    }

    Component.onCompleted: refresh()

    onWifiEnabledChanged: {
        if (!root.wifiEnabled) {
            root.wifiConnected = false;
            root.wifiSsid = "Off";
            root.wifiStrength = 0;
        } else if (!root.wifiConnected && root.wifiSsid === "Off") {
            root.wifiSsid = "Disconnected";
        }
    }

    Connections {
        target: ShellState
        function onActiveBarMenuChanged() {
            if (ShellState.activeBarMenu === "network" && !nmIpProc.running)
                nmIpProc.running = true;
        }
    }

    // Split nmcli -t line respecting escaped colons (\:)
    function splitNmcli(line) {
        const out = [];
        let cur = "";
        for (let i = 0; i < line.length; ++i) {
            if (line[i] === "\\" && i + 1 < line.length && (line[i + 1] === ":" || line[i + 1] === "\\")) {
                cur += line[i + 1];
                ++i;
            } else if (line[i] === ":") {
                out.push(cur);
                cur = "";
            } else {
                cur += line[i];
            }
        }
        out.push(cur);
        return out;
    }

    function refresh() {
        if (!nmStatusProc.running)
            nmStatusProc.running = true;
        if (!nmWifiRadioProc.running)
            nmWifiRadioProc.running = true;
        if (ShellState.activeBarMenu === "network" && !nmIpProc.running)
            nmIpProc.running = true;
    }

    function toggleWifi() {
        if (wifiToggleProc.running)
            return;
        const next = !root.wifiEnabled;
        root.wifiEnabled = next;
        wifiToggleProc.command = ["nmcli", "radio", "wifi", next ? "on" : "off"];
        wifiToggleProc.running = true;
    }

    function toggleBluetooth() {
        if (!root.btAdapter || root.btBusy || root.btBlocked)
            return;
        if (root.btAdapter.enabled && root.btAdapter.discovering)
            root.btAdapter.discovering = false;
        root.btAdapter.enabled = !root.btAdapter.enabled;
    }

    Process {
        id: nmWifiRadioProc
        command: ["nmcli", "radio", "wifi"]
        environment: ({ LC_ALL: "C" })
        stdout: SplitParser {
            onRead: line => {
                if (!wifiToggleProc.running)
                    root.wifiEnabled = line.trim().toLowerCase() === "enabled";
            }
        }
    }

    Process {
        id: nmStatusProc
        command: ["nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device"]
        environment: ({ LC_ALL: "C" })
        property bool foundWifi: false
        property bool foundEth: false
        property string foundSsid: ""
        property string foundWifiDev: ""
        onStarted: {
            foundWifi = false;
            foundEth = false;
            foundSsid = "";
            foundWifiDev = "";
        }
        stdout: SplitParser {
            onRead: line => {
                const parts = root.splitNmcli(line.trim());
                if (parts.length < 4)
                    return;
                const devName = parts[0];
                const devType = parts[1];
                const state = parts[2];
                const conn = parts.slice(3).join(":");
                const isConnected = state === "connected" || state.startsWith("connected ");
                if (devType === "ethernet" && isConnected) {
                    nmStatusProc.foundEth = true;
                } else if (devType === "wifi") {
                    if (!nmStatusProc.foundWifiDev)
                        nmStatusProc.foundWifiDev = devName;
                    if (isConnected) {
                        nmStatusProc.foundWifi = true;
                        nmStatusProc.foundWifiDev = devName;
                        nmStatusProc.foundSsid = conn || "Wi-Fi";
                    }
                }
            }
        }
        onExited: {
            root.ethernetConnected = foundEth;
            root.wifiDeviceName = foundWifiDev;
            root.wifiConnected = foundWifi;
            if (foundWifi) {
                root.wifiSsid = foundSsid;
                if (!nmSignalProc.running)
                    nmSignalProc.running = true;
            } else {
                root.wifiSsid = root.wifiEnabled ? "Disconnected" : "Off";
                root.wifiStrength = 0;
            }
        }
    }

    Process {
        id: nmSignalProc
        command: ["nmcli", "-t", "-f", "IN-USE,SIGNAL", "device", "wifi", "list", "--rescan", "no"]
        environment: ({ LC_ALL: "C" })
        property int bestSignal: -1
        onStarted: bestSignal = -1
        stdout: SplitParser {
            onRead: line => {
                const parts = root.splitNmcli(line.trim());
                if (parts.length >= 2 && parts[0] === "*") {
                    const sig = parseInt(parts[1], 10);
                    if (Number.isFinite(sig)) {
                        const clamped = Math.max(0, Math.min(100, sig));
                        nmSignalProc.bestSignal = Math.max(nmSignalProc.bestSignal, clamped);
                    }
                }
            }
        }
        onExited: {
            root.wifiStrength = bestSignal >= 0 ? bestSignal : 0;
        }
    }

    Process {
        id: nmIpProc
        command: ["ip", "-4", "route", "get", "1.1.1.1"]
        environment: ({ LC_ALL: "C" })
        property string foundIp: ""
        onStarted: foundIp = ""
        stdout: SplitParser {
            onRead: line => {
                const m = line.match(/\bsrc\s+(\d+\.\d+\.\d+\.\d+)\b/);
                if (m && m[1] && !nmIpProc.foundIp)
                    nmIpProc.foundIp = m[1];
            }
        }
        onExited: root.ipAddress = foundIp
    }

    Process {
        id: wifiToggleProc
        environment: ({ LC_ALL: "C" })
        onExited: root.refresh()
    }

    Timer {
        id: monitorDebounce
        interval: 400
        repeat: false
        onTriggered: root.refresh()
    }

    Process {
        id: nmMonitorProc
        running: true
        command: ["nmcli", "monitor"]
        environment: ({ LC_ALL: "C" })
        stdout: SplitParser {
            onRead: () => {
                monitorDebounce.restart();
            }
        }
        onExited: nmMonitorRestart.restart()
    }

    Timer {
        id: nmMonitorRestart
        interval: 5000
        repeat: false
        onTriggered: {
            if (!nmMonitorProc.running)
                nmMonitorProc.running = true;
        }
    }

    // Slow fallback poll only for Wi-Fi signal strength while connected
    Timer {
        id: signalTimer
        interval: 20000
        running: root.wifiConnected
        repeat: true
        onTriggered: {
            if (!nmSignalProc.running)
                nmSignalProc.running = true;
        }
    }
}
