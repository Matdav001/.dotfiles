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
        if (active) {
            root._prevTotal = 0;
            root._prevIdle = 0;
            if (!pollProc.running)
                pollProc.running = true;
            quickFollowUpTimer.restart();
        } else {
            quickFollowUpTimer.stop();
        }
    }

    Timer {
        id: quickFollowUpTimer
        interval: 220
        repeat: false
        onTriggered: {
            if (root.active && !pollProc.running)
                pollProc.running = true;
        }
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
        environment: ({ LC_ALL: "C" })
        command: [
            "sh", "-c",
            "read -r statline < /proc/stat && echo \"$statline\"; "
            + "awk '/^(MemTotal|MemAvailable|SwapTotal|SwapFree):/{print $1,$2}' /proc/meminfo; "
            + "read -r upline < /proc/uptime && echo \"UPTIME $upline\"; "
            + "read -r loadline < /proc/loadavg && echo \"LOADAVG $loadline\"; "
            + "df -B1 --output=used,size,pcent / | awk 'NR==2{print \"DISK\",$1,$2,$3}'; "
            + "ps -eo %cpu=,%mem=,comm= --sort=-%cpu | head -n 4 | awk '{cpu=$1; mem=$2; $1=$2=\"\"; sub(/^[ \\t]+/, \"\"); print \"PROC\\t\" cpu \"\\t\" mem \"\\t\" $0}'; "
            + "for d in /sys/class/hwmon/hwmon*; do "
            + "  read -r n < \"$d/name\" 2>/dev/null || continue; "
            + "  t=\"\"; "
            + "  for tf in \"$d\"/temp*_input; do "
            + "    [ -r \"$tf\" ] && read -r t < \"$tf\" 2>/dev/null && [ -n \"$t\" ] && break; "
            + "  done; "
            + "  [ -n \"$t\" ] && echo \"HWMON $n $t\"; "
            + "done; "
            + "for g in /sys/class/drm/card*/device; do "
            + "  if [ -r \"$g/power/runtime_status\" ]; then "
            + "    read -r rs < \"$g/power/runtime_status\" 2>/dev/null || rs=\"\"; "
            + "    [ \"$rs\" = \"suspended\" ] && continue; "
            + "  fi; "
            + "  if [ -r \"$g/gpu_busy_percent\" ]; then "
            + "    read -r gb < \"$g/gpu_busy_percent\" 2>/dev/null && echo \"GPUBUSY $gb\"; "
            + "    [ -r \"$g/mem_info_vram_used\" ] && read -r vu < \"$g/mem_info_vram_used\" 2>/dev/null && echo \"VRAMUSED $vu\"; "
            + "    [ -r \"$g/mem_info_vram_total\" ] && read -r vt < \"$g/mem_info_vram_total\" 2>/dev/null && echo \"VRAMTOTAL $vt\"; "
            + "    break; "
            + "  fi; "
            + "done"
        ]

        property real cpuTotalFound: 0
        property real cpuIdleFound: 0
        property real memTotalKb: 0
        property real memAvailKb: 0
        property real swapTotalKb: 0
        property real swapFreeKb: 0
        property string loadAvgFound: ""
        property real uptimeFound: -1
        property real diskUsedFound: -1
        property real diskTotalFound: -1
        property int diskPctFound: -1
        property var collectedProcs: []
        property real cpuTempFound: -1
        property real gpuTempFound: -1
        property real nvmeTempFound: -1
        property int gpuBusyFound: -1
        property real vramUsedBytes: -1
        property real vramTotalBytes: -1

        onStarted: {
            cpuTotalFound = 0;
            cpuIdleFound = 0;
            memTotalKb = 0;
            memAvailKb = 0;
            swapTotalKb = 0;
            swapFreeKb = 0;
            loadAvgFound = "";
            uptimeFound = -1;
            diskUsedFound = -1;
            diskTotalFound = -1;
            diskPctFound = -1;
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
                        // Sum user..steal (indices 1..8) to avoid double-counting guest/guest_nice
                        let total = 0;
                        const limit = Math.min(9, p.length);
                        for (let i = 1; i < limit; ++i)
                            total += Number(p[i]) || 0;
                        const idle = (Number(p[4]) || 0) + (Number(p[5]) || 0);
                        pollProc.cpuTotalFound = total;
                        pollProc.cpuIdleFound = idle;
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
                    const lp = s.substring(8).trim().split(/\s+/);
                    if (lp.length >= 3)
                        pollProc.loadAvgFound = lp[0] + " " + lp[1] + " " + lp[2];
                } else if (s.startsWith("PROC\t")) {
                    const p = s.split("\t");
                    if (p.length >= 4) {
                        pollProc.collectedProcs.push({
                            name: p.slice(3).join("\t").trim() || "process",
                            cpu: parseFloat(p[1]) || 0,
                            mem: parseFloat(p[2]) || 0
                        });
                    }
                } else if (s.startsWith("UPTIME ")) {
                    const up = parseFloat(s.split(/\s+/)[1]);
                    if (Number.isFinite(up) && up > 0)
                        pollProc.uptimeFound = up;
                } else if (s.startsWith("DISK ")) {
                    const p = s.split(/\s+/);
                    if (p.length >= 4) {
                        const used = parseFloat(p[1]) || 0;
                        const total = parseFloat(p[2]) || 0;
                        pollProc.diskUsedFound = used;
                        pollProc.diskTotalFound = total;
                        const parsedPct = parseInt(p[3], 10);
                        pollProc.diskPctFound = Number.isFinite(parsedPct)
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

            if (cpuTotalFound > 0) {
                if (root._prevTotal > 0 && cpuTotalFound > root._prevTotal) {
                    const dTotal = cpuTotalFound - root._prevTotal;
                    const dIdle = cpuIdleFound - root._prevIdle;
                    const pct = Math.round(((dTotal - dIdle) / dTotal) * 100);
                    root.cpuPercent = Math.max(0, Math.min(100, pct));
                    root.cpuHistory = root._pushHistory(root.cpuHistory, root.cpuPercent);
                }
                root._prevTotal = cpuTotalFound;
                root._prevIdle = cpuIdleFound;
            }

            if (loadAvgFound !== "")
                root.loadAvgText = loadAvgFound;

            if (uptimeFound > 0)
                root.uptimeText = root._formatUptime(uptimeFound);

            if (diskTotalFound > 0) {
                root.diskUsedGb = diskUsedFound / 1073741824.0;
                root.diskTotalGb = diskTotalFound / 1073741824.0;
                root.diskPercent = Math.max(0, Math.min(100, diskPctFound));
            }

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
