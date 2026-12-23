pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property int historyLength: 30
    readonly property bool active: ShellState.activeBarMenu === "sysinfo"

    property int cpuPercent: 0
    property real cpuTempC: -1
    property var cpuHistory: []

    property real memUsedGb: 0
    property real memTotalGb: 0
    property int memPercent: 0
    property var memHistory: []

    property real swapUsedGb: 0
    property real swapTotalGb: 0
    property int swapPercent: 0
    property string loadAvgText: ""
    property var topProcesses: []

    property int gpuPercent: -1
    property real gpuTempC: -1
    property real vramUsedGb: -1
    property real vramTotalGb: -1
    property int vramPercent: -1
    property var gpuHistory: []

    property real nvmeTempC: -1
    property real diskUsedGb: 0
    property real diskTotalGb: 0
    property int diskPercent: 0
    property string uptimeText: ""

    property real _prevTotal: 0
    property real _prevIdle: 0

    function _pushHistory(arr, value) {
        const next = arr.slice();
        next.push(Math.max(0, Math.min(100, value)));
        while (next.length > root.historyLength)
            next.shift();
        return next;
    }

    function _formatUptime(sec) {
        if (!sec || sec < 0)
            return "";
        const days = Math.floor(sec / 86400);
        const hrs = Math.floor((sec % 86400) / 3600);
        const mins = Math.floor((sec % 3600) / 60);
        if (days > 0)
            return days + "d " + hrs + "h";
        if (hrs > 0)
            return hrs + "h " + mins + "m";
        return mins + "m";
    }

    onActiveChanged: {
        if (active && !pollProc.running)
            pollProc.running = true;
    }

    Timer {
        interval: 2000
        running: root.active
        repeat: true
        onTriggered: {
            if (!pollProc.running)
                pollProc.running = true;
        }
    }

    Process {
        id: pollProc
        command: [
            "sh", "-c",
            "head -n1 /proc/stat; "
            + "awk '/^(MemTotal|MemAvailable|SwapTotal|SwapFree):/{print $1,$2}' /proc/meminfo; "
            + "echo \"UPTIME $(cat /proc/uptime)\"; "
            + "echo \"LOADAVG $(awk '{print $1,$2,$3}' /proc/loadavg)\"; "
            + "df -B1 / | awk 'NR==2{print \"DISK\",$3,$2,$5}'; "
            + "ps -eo comm=,%cpu=,%mem= --sort=-%cpu | head -n 4 | awk '{print \"PROC\",$1,$2,$3}'; "
            + "for d in /sys/class/hwmon/hwmon*; do "
            + "  n=$(cat \"$d/name\" 2>/dev/null); "
            + "  t=$(cat \"$d/temp1_input\" 2>/dev/null); "
            + "  [ -n \"$n\" ] && [ -n \"$t\" ] && echo \"HWMON $n $t\"; "
            + "done; "
            + "for g in /sys/class/drm/card*/device; do "
            + "  if [ -r \"$g/gpu_busy_percent\" ]; then "
            + "    echo \"GPUBUSY $(cat \"$g/gpu_busy_percent\")\"; "
            + "    [ -r \"$g/mem_info_vram_used\" ] && echo \"VRAMUSED $(cat \"$g/mem_info_vram_used\")\"; "
            + "    [ -r \"$g/mem_info_vram_total\" ] && echo \"VRAMTOTAL $(cat \"$g/mem_info_vram_total\")\"; "
            + "    break; "
            + "  fi; "
            + "done"
        ]

        property real memTotalKb: 0
        property real memAvailKb: 0
        property real swapTotalKb: 0
        property real swapFreeKb: 0
        property var collectedProcs: []
        property real cpuTempFound: -1
        property real gpuTempFound: -1
        property real nvmeTempFound: -1
        property int gpuBusyFound: -1
        property real vramUsedBytes: -1
        property real vramTotalBytes: -1

        onStarted: {
            memTotalKb = 0;
            memAvailKb = 0;
            swapTotalKb = 0;
            swapFreeKb = 0;
            collectedProcs = [];
            cpuTempFound = -1;
            gpuTempFound = -1;
            nvmeTempFound = -1;
            gpuBusyFound = -1;
            vramUsedBytes = -1;
            vramTotalBytes = -1;
        }

        stdout: SplitParser {
            onRead: line => {
                const s = line.trim();
                if (!s)
                    return;

                if (s.startsWith("cpu ")) {
                    const p = s.split(/\s+/);
                    if (p.length >= 5) {
                        let total = 0;
                        for (let i = 1; i < p.length; ++i)
                            total += Number(p[i]) || 0;
                        const idle = (Number(p[4]) || 0) + (Number(p[5]) || 0);
                        if (root._prevTotal > 0 && total > root._prevTotal) {
                            const dTotal = total - root._prevTotal;
                            const dIdle = idle - root._prevIdle;
                            const pct = Math.round(((dTotal - dIdle) / dTotal) * 100);
                            root.cpuPercent = Math.max(0, Math.min(100, pct));
                            root.cpuHistory = root._pushHistory(root.cpuHistory, root.cpuPercent);
                        }
                        root._prevTotal = total;
                        root._prevIdle = idle;
                    }
                } else if (s.startsWith("MemTotal:")) {
                    pollProc.memTotalKb = parseFloat(s.split(/\s+/)[1]) || 0;
                } else if (s.startsWith("MemAvailable:")) {
                    pollProc.memAvailKb = parseFloat(s.split(/\s+/)[1]) || 0;
                } else if (s.startsWith("SwapTotal:")) {
                    pollProc.swapTotalKb = parseFloat(s.split(/\s+/)[1]) || 0;
                } else if (s.startsWith("SwapFree:")) {
                    pollProc.swapFreeKb = parseFloat(s.split(/\s+/)[1]) || 0;
                } else if (s.startsWith("LOADAVG ")) {
                    root.loadAvgText = s.substring(8).trim();
                } else if (s.startsWith("PROC ")) {
                    const p = s.split(/\s+/);
                    if (p.length >= 4) {
                        pollProc.collectedProcs.push({
                            name: p[1],
                            cpu: parseFloat(p[2]) || 0,
                            mem: parseFloat(p[3]) || 0
                        });
                    }
                } else if (s.startsWith("UPTIME ")) {
                    const up = parseFloat(s.split(/\s+/)[1]);
                    if (Number.isFinite(up) && up > 0)
                        root.uptimeText = root._formatUptime(up);
                } else if (s.startsWith("DISK ")) {
                    const p = s.split(/\s+/);
                    if (p.length >= 4) {
                        const used = parseFloat(p[1]) || 0;
                        const total = parseFloat(p[2]) || 0;
                        root.diskUsedGb = used / 1073741824.0;
                        root.diskTotalGb = total / 1073741824.0;
                        const parsedPct = parseInt(p[3], 10);
                        root.diskPercent = Number.isFinite(parsedPct)
                            ? parsedPct
                            : (total > 0 ? Math.round((used / total) * 100) : 0);
                    }
                } else if (s.startsWith("HWMON ")) {
                    const p = s.split(/\s+/);
                    if (p.length >= 3) {
                        const name = p[1];
                        const rawTemp = parseFloat(p[2]);
                        if (!Number.isFinite(rawTemp))
                            return;
                        const tempC = rawTemp / 1000.0;
                        if ((name === "k10temp" || name === "coretemp" || name === "zenpower" || name === "cpu_thermal") && pollProc.cpuTempFound < 0)
                            pollProc.cpuTempFound = tempC;
                        else if ((name === "amdgpu" || name === "nvidia" || name === "i915" || name === "xe") && pollProc.gpuTempFound < 0)
                            pollProc.gpuTempFound = tempC;
                        else if (name === "nvme" && pollProc.nvmeTempFound < 0)
                            pollProc.nvmeTempFound = tempC;
                    }
                } else if (s.startsWith("GPUBUSY ")) {
                    const v = parseInt(s.split(/\s+/)[1], 10);
                    if (Number.isFinite(v))
                        pollProc.gpuBusyFound = v;
                } else if (s.startsWith("VRAMUSED ")) {
                    const v = parseFloat(s.split(/\s+/)[1]);
                    if (Number.isFinite(v) && v >= 0)
                        pollProc.vramUsedBytes = v;
                } else if (s.startsWith("VRAMTOTAL ")) {
                    const v = parseFloat(s.split(/\s+/)[1]);
                    if (Number.isFinite(v) && v >= 0)
                        pollProc.vramTotalBytes = v;
                }
            }
        }

        onExited: exitCode => {
            if (exitCode !== 0)
                return;

            if (memTotalKb > 0) {
                const usedKb = Math.max(0, memTotalKb - memAvailKb);
                root.memTotalGb = memTotalKb / 1048576.0;
                root.memUsedGb = usedKb / 1048576.0;
                root.memPercent = Math.round((usedKb / memTotalKb) * 100);
                root.memHistory = root._pushHistory(root.memHistory, root.memPercent);
            }

            if (swapTotalKb > 0) {
                const usedSwapKb = Math.max(0, swapTotalKb - swapFreeKb);
                root.swapTotalGb = swapTotalKb / 1048576.0;
                root.swapUsedGb = usedSwapKb / 1048576.0;
                root.swapPercent = Math.round((usedSwapKb / swapTotalKb) * 100);
            } else {
                root.swapTotalGb = 0;
                root.swapUsedGb = 0;
                root.swapPercent = 0;
            }

            root.topProcesses = pollProc.collectedProcs.slice(0, 4);

            root.cpuTempC = cpuTempFound;
            root.gpuTempC = gpuTempFound;
            root.nvmeTempC = nvmeTempFound;

            if (gpuBusyFound >= 0) {
                root.gpuPercent = Math.max(0, Math.min(100, gpuBusyFound));
                root.gpuHistory = root._pushHistory(root.gpuHistory, root.gpuPercent);
            } else {
                root.gpuPercent = -1;
            }

            if (vramUsedBytes >= 0 && vramTotalBytes > 0) {
                root.vramUsedGb = vramUsedBytes / 1073741824.0;
                root.vramTotalGb = vramTotalBytes / 1073741824.0;
                root.vramPercent = Math.round((vramUsedBytes / vramTotalBytes) * 100);
            } else {
                root.vramUsedGb = -1;
                root.vramTotalGb = -1;
                root.vramPercent = -1;
            }
        }
    }
}
