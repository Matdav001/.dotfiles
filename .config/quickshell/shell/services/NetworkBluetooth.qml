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
    property int wifiStrength: 0
    property bool ethernetConnected: false
    property string ipAddress: ""

    // Native Quickshell.Bluetooth reactive state (zero subprocess polling)
    readonly property BluetoothAdapter btAdapter: Bluetooth.defaultAdapter
    readonly property bool btAvailable: root.btAdapter !== null
    readonly property bool btEnabled: root.btAdapter ? root.btAdapter.enabled : false

    readonly property var _btConnectedDevices: {
        const list = Bluetooth.devices ? Bluetooth.devices.values : [];
        const out = [];
        for (let i = 0; i < list.length; ++i) {
            if (list[i] && list[i].connected)
                out.push(list[i]);
        }
        return out;
    }

    readonly property int btConnectedCount: root._btConnectedDevices.length
    readonly property string btDeviceName: root._btConnectedDevices.length > 0
        ? (root._btConnectedDevices[0].name || root._btConnectedDevices[0].deviceName || "Connected")
        : ""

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

    // Split nmcli -t line respecting escaped colons (\:)
    function _splitNmcli(line) {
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
        if (!nmIpProc.running)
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
        if (root.btAdapter) {
            root.btAdapter.enabled = !root.btAdapter.enabled;
        }
    }

    Process {
        id: nmWifiRadioProc
        command: ["nmcli", "radio", "wifi"]
        stdout: SplitParser {
            onRead: line => {
                if (!wifiToggleProc.running)
                    root.wifiEnabled = line.trim().toLowerCase() === "enabled";
            }
        }
    }

    Process {
        id: nmStatusProc
        command: ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "device"]
        property bool foundWifi: false
        property bool foundEth: false
        property string foundSsid: ""
        onStarted: {
            foundWifi = false;
            foundEth = false;
            foundSsid = "";
        }
        stdout: SplitParser {
            onRead: line => {
                const parts = root._splitNmcli(line.trim());
                if (parts.length < 3)
                    return;
                const devType = parts[0];
                const state = parts[1];
                const conn = parts.slice(2).join(":");
                if (devType === "ethernet" && state === "connected") {
                    nmStatusProc.foundEth = true;
                } else if (devType === "wifi" && state === "connected") {
                    nmStatusProc.foundWifi = true;
                    nmStatusProc.foundSsid = conn || "Wi-Fi";
                }
            }
        }
        onExited: {
            root.ethernetConnected = foundEth;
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
        property int bestSignal: -1
        onStarted: bestSignal = -1
        stdout: SplitParser {
            onRead: line => {
                const parts = root._splitNmcli(line.trim());
                if (parts.length >= 2 && parts[0] === "*") {
                    const sig = parseInt(parts[1], 10);
                    if (Number.isFinite(sig))
                        nmSignalProc.bestSignal = Math.max(0, Math.min(100, sig));
                }
            }
        }
        onExited: {
            if (bestSignal >= 0)
                root.wifiStrength = bestSignal;
        }
    }

    Process {
        id: nmIpProc
        command: ["sh", "-c", "ip -4 -o addr show scope global 2>/dev/null | awk '{print $4}' | head -n 1 | cut -d/ -f1"]
        property string foundIp: ""
        onStarted: foundIp = ""
        stdout: SplitParser {
            onRead: line => {
                const s = line.trim();
                if (s && !nmIpProc.foundIp)
                    nmIpProc.foundIp = s;
            }
        }
        onExited: root.ipAddress = foundIp
    }

    Process {
        id: wifiToggleProc
        onExited: root.refresh()
    }

    Timer {
        id: refreshTimer
        interval: 6000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }
}
