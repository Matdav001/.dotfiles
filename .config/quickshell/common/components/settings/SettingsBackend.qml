import QtQuick
import Quickshell
import Quickshell.Io

// Shared backend state and queued command runner for SettingsView pages.
QtObject {
    id: backend

    // Live hardware brightness state (synced via brightnessctl)
    property bool brightnessAvailable: false
    property real brightnessValue: 0.75
    property string _brightnessDevice: ""
    property int _pendingBrightnessPct: -1

    // Local IP / network info
    property string localIpAddress: "—"
    property string netGateway: "—"
    property string netDns: "—"

    // Hyprland live state (queried via hyprctl)
    property var hyprMonitors: []
    property var hyprBinds: []
    property int hyprGapsIn: 5
    property int hyprGapsOut: 10
    property int hyprBorderSize: 2
    property int hyprRounding: 10
    property bool hyprBlurEnabled: true
    property bool hyprAnimEnabled: true
    property string hyprLayout: "dwindle"
    property int hyprFollowMouse: 1
    property int hyprVrr: 0
    property int hyprRepeatRate: 25
    property int hyprRepeatDelay: 600
    property bool hyprNumlockDefault: false
    property real hyprSensitivity: 0.0
    property string hyprAccelProfile: "adaptive"
    property bool hyprNaturalScroll: false
    property bool hyprTouchpadTap: true
    property bool hyprTouchpadNaturalScroll: false
    property bool hyprTouchpadDisableWhileTyping: true
    property bool hyprResizeOnBorder: false
    property bool hyprDimInactive: false
    property real hyprDimStrength: 0.2
    property bool nightLightEnabled: false
    property int nightLightTemp: 4500
    property string hyprKbLayout: "us"
    property string hyprKbOptions: ""

    // System & Time info
    property bool ntpEnabled: true
    property string systemTimezone: "—"
    property string sysLocale: "—"
    property string sysHostname: "—"
    property string sysOsName: "Linux"
    property string sysKernel: "—"
    property string sysCpu: "—"
    property string sysGpu: "—"
    property string sysUptime: "—"
    property string sysMemory: "—"
    property string sysDiskRoot: "—"
    property string sysDiskHome: "—"
    property string defaultBrowser: "—"
    property string defaultFileManager: "—"
    property bool hypridleRunning: false
    property bool caffeineEnabled: false
    property bool powerProfilesAvailable: false

    // FIFO action queue
    property var _actionQueue: []
    property bool _currentRefreshAfter: false

    function runAction(cmd, refreshAfter) {
        backend._actionQueue.push({ cmd: cmd, refreshAfter: Boolean(refreshAfter) });
        backend._drainQueue();
    }

    function _drainQueue() {
        if (actionProc.running || backend._actionQueue.length === 0)
            return;
        const item = backend._actionQueue.shift();
        backend._currentRefreshAfter = item.refreshAfter;
        actionProc.command = item.cmd;
        actionProc.running = true;
    }

    function setHyprKeyword(key, val) {
        const luaKey = String(key).replace(/:/g, ".").replace(/-/g, "_");
        let luaVal;
        if (typeof val === "boolean")
            luaVal = val ? "true" : "false";
        else if (typeof val === "number" && Number.isFinite(val))
            luaVal = String(val);
        else
            luaVal = JSON.stringify(String(val));
        backend.runAction(["hyprctl", "eval", "hl.config({ [" + JSON.stringify(luaKey) + "] = " + luaVal + " })"], false);
    }

    function reloadHyprland() {
        backend.runAction(["hyprctl", "reload"], true);
    }

    function setMonitorConfig(mon, newScale, newTransform) {
        if (!mon)
            return;
        const sc = newScale !== undefined ? newScale : (mon.scale || 1.0);
        const tr = newTransform !== undefined ? newTransform : (mon.transform || 0);
        const refresh = Number.isFinite(mon.refreshRate) ? Number(mon.refreshRate).toFixed(2) : "60.00";
        const mode = mon.width + "x" + mon.height + "@" + refresh;
        const pos = mon.x + "x" + mon.y;
        const lua = "hl.monitor({ output = " + JSON.stringify(mon.name)
            + ", mode = " + JSON.stringify(mode)
            + ", position = " + JSON.stringify(pos)
            + ", scale = " + Number(sc)
            + ", transform = " + Math.round(Number(tr)) + " })";
        backend.runAction(["hyprctl", "eval", lua], true);
    }

    function setNightLight(enabled, temp) {
        const targetTemp = (typeof temp === "number" && Number.isFinite(temp) && temp >= 1000)
            ? Math.round(temp)
            : backend.nightLightTemp;
        backend.nightLightTemp = targetTemp;
        backend.nightLightEnabled = enabled;
        if (enabled) {
            backend.runAction([
                "sh", "-c",
                "pkill -x hyprsunset 2>/dev/null || true; "
                + "for i in 1 2 3 4 5 6 7 8 9 10; do pgrep -x hyprsunset >/dev/null || break; sleep 0.05; done; "
                + "command -v hyprsunset >/dev/null 2>&1 || exit 127; "
                + "nohup hyprsunset -t \"$1\" </dev/null >/dev/null 2>&1 &",
                "_",
                String(targetTemp)
            ], true);
        } else {
            backend.runAction(["sh", "-c", "pkill -x hyprsunset 2>/dev/null || true"], true);
        }
    }

    function setHypridle(enabled) {
        backend.hypridleRunning = enabled;
        if (enabled) {
            backend.runAction([
                "sh", "-c",
                "pgrep -x hypridle >/dev/null 2>&1 && exit 0; "
                + "command -v hypridle >/dev/null 2>&1 || exit 127; "
                + "nohup hypridle </dev/null >/dev/null 2>&1 &"
            ], true);
        } else {
            backend.runAction(["sh", "-c", "pkill -x hypridle 2>/dev/null || true"], true);
        }
    }

    function setCaffeine(enabled) {
        backend.caffeineEnabled = enabled;
        if (enabled) {
            backend.runAction([
                "sh", "-c",
                "pkill -f '^systemd-inhibit .*quickshell-awake' 2>/dev/null || true; "
                + "nohup systemd-inhibit --what=idle:sleep --who=quickshell-awake --why='User requested Keep Awake' sleep infinity </dev/null >/dev/null 2>&1 &"
            ], true);
        } else {
            backend.runAction(["sh", "-c", "pkill -f '^systemd-inhibit .*quickshell-awake' 2>/dev/null || true"], true);
        }
    }

    function lockScreen() {
        Quickshell.execDetached([
            "sh", "-c",
            "command -v hyprlock >/dev/null 2>&1 && exec hyprlock || exec loginctl lock-session"
        ]);
    }

    function openConfigFolder() {
        if (ConfigService.configDir !== "")
            Quickshell.execDetached(["xdg-open", ConfigService.configDir]);
    }

    function formatModMask(mask) {
        const mods = [];
        if (mask & 64) mods.push("SUPER");
        if (mask & 8)  mods.push("ALT");
        if (mask & 4)  mods.push("CTRL");
        if (mask & 1)  mods.push("SHIFT");
        return mods.join(" + ");
    }

    function formatKeyCombo(mask, key) {
        const mod = backend.formatModMask(mask || 0);
        const k = key || "";
        if (mod && k)
            return mod + " + " + k;
        return mod || k;
    }

    function _applyBrightnessPct(pct) {
        if (brightnessSetProc.running) {
            backend._pendingBrightnessPct = pct;
            return;
        }
        const args = ["brightnessctl"];
        if (backend._brightnessDevice !== "") {
            args.push("-d");
            args.push(backend._brightnessDevice);
        } else {
            args.push("-c");
            args.push("backlight");
        }
        args.push("-q");
        args.push("set");
        args.push(pct + "%");
        brightnessSetProc.command = args;
        brightnessSetProc.running = true;
    }

    function setBrightness(normVal) {
        if (!backend.brightnessAvailable || !Number.isFinite(normVal))
            return;
        const clamped = Math.max(0.02, Math.min(1.0, normVal));
        backend.brightnessValue = clamped;
        backend._applyBrightnessPct(Math.round(clamped * 100));
    }

    function refreshSystemInfo() {
        if (!sysQueryProc.running)
            sysQueryProc.running = true;
    }

    function _normalizeHyprStr(v) {
        return v === "[[EMPTY]]" ? "" : v;
    }

    property Process _sysQueryProc: Process {
        id: sysQueryProc
        running: true
        environment: ({ LC_ALL: "C" })
        command: [
            "sh", "-c",
            "command -v brightnessctl >/dev/null 2>&1 && brightnessctl -c backlight -m 2>/dev/null | awk -F, '$2==\"backlight\"{print \"BRIGHT=\" $1 \",\" $4; exit}'; " +
            "echo \"HOST=$(hostname 2>/dev/null || echo unknown)\"; " +
            "echo \"KERNEL=$(uname -r 2>/dev/null || echo unknown)\"; " +
            "OS=$(grep -m1 '^PRETTY_NAME=' /etc/os-release 2>/dev/null | cut -d= -f2- | tr -d '\"'); echo \"OS=${OS:-Linux}\"; " +
            "CPU=$(grep -m1 'model name' /proc/cpuinfo 2>/dev/null | cut -d: -f2- | sed 's/^[[:space:]]*//;s/[[:space:]]*$//'); echo \"CPU=${CPU:-unknown}\"; " +
            "GPU=$(command -v lspci >/dev/null 2>&1 && lspci 2>/dev/null | grep -iE 'vga|3d|display' | head -n1 | sed 's/^[^ ]* [^:]*: //;s/^[[:space:]]*//;s/[[:space:]]*$//'); echo \"GPU=${GPU:-—}\"; " +
            "UPT=$(uptime -p 2>/dev/null | sed 's/^up //'); echo \"UPT=${UPT:-—}\"; " +
            "echo \"LOCALE=${LANG:-C}\"; " +
            "MEM=$(free -h 2>/dev/null | awk '/^Mem:/ {print $3 \" / \" $2}'); echo \"MEM=${MEM:-unknown}\"; " +
            "DROOT=$(df -h / 2>/dev/null | awk 'NR==2 {print $3 \" / \" $2 \" (\" $5 \")\"}'); echo \"DROOT=${DROOT:-—}\"; " +
            "DHOME=$(df -h \"$HOME\" 2>/dev/null | awk 'NR==2 {print $3 \" / \" $2 \" (\" $5 \")\"}'); echo \"DHOME=${DHOME:-—}\"; " +
            "GW=$(ip route show default 2>/dev/null | awk '/default/ {print $3; exit}'); echo \"GW=${GW:-—}\"; " +
            "DNS=$(awk '/^nameserver/ {print $2; exit}' /etc/resolv.conf 2>/dev/null); echo \"DNS=${DNS:-—}\"; " +
            "BRW=$(command -v xdg-settings >/dev/null 2>&1 && xdg-settings get default-web-browser 2>/dev/null); echo \"BRW=${BRW:-—}\"; " +
            "FMGR=$(command -v xdg-mime >/dev/null 2>&1 && xdg-mime query default inode/directory 2>/dev/null); echo \"FMGR=${FMGR:-—}\"; " +
            "if pgrep -x hypridle >/dev/null 2>&1; then echo \"HYPRIDLE=1\"; else echo \"HYPRIDLE=0\"; fi; " +
            "nlpid=$(pgrep -xo hyprsunset 2>/dev/null || true); if [ -n \"$nlpid\" ]; then echo \"NIGHTLIGHT=1\"; nlcmd=$(tr '\\0' ' ' < \"/proc/$nlpid/cmdline\" 2>/dev/null || true); echo \"NIGHTLIGHTCMD=$nlcmd\"; else echo \"NIGHTLIGHT=0\"; fi; " +
            "if pgrep -f '^systemd-inhibit .*quickshell-awake' >/dev/null 2>&1; then echo \"CAFFEINE=1\"; else echo \"CAFFEINE=0\"; fi; " +
            "if busctl --system get-property org.freedesktop.UPower.PowerProfiles /org/freedesktop/UPower/PowerProfiles org.freedesktop.UPower.PowerProfiles ActiveProfile >/dev/null 2>&1; then echo \"PPD=1\"; else echo \"PPD=0\"; fi; " +
            "IP=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i==\"src\"){print $(i+1); exit}}'); echo \"IP=${IP:-Disconnected}\"; " +
            "if command -v timedatectl >/dev/null 2>&1; then " +
            "  echo \"TZ=$(timedatectl show -p Timezone --value 2>/dev/null)\"; " +
            "  echo \"NTP=$(timedatectl show -p NTP --value 2>/dev/null)\"; " +
            "fi; " +
            "if command -v hyprctl >/dev/null 2>&1; then " +
            "  echo \"MONITORS=$(hyprctl -j monitors 2>/dev/null | tr -d '\\n')\"; " +
            "  python3 -c 'import json, subprocess\n" +
            "def run(args):\n" +
            "    try:\n" +
            "        return json.loads(subprocess.check_output(args, stderr=subprocess.DEVNULL).decode())\n" +
            "    except Exception:\n" +
            "        return None\n" +
            "b = run([\"hyprctl\", \"-j\", \"binds\"])\n" +
            "if isinstance(b, list):\n" +
            "    compact = [{\"modmask\": x.get(\"modmask\", 0), \"key\": x.get(\"key\", \"\"), \"dispatcher\": x.get(\"dispatcher\", \"\"), \"arg\": x.get(\"arg\", \"\"), \"description\": x.get(\"description\", \"\")} for x in b]\n" +
            "    print(\"BINDS=\" + json.dumps(compact))\n" +
            "opts = [\"general:gaps_in\",\"general:gaps_out\",\"general:border_size\",\"general:layout\",\"general:resize_on_border\",\"decoration:rounding\",\"decoration:blur:enabled\",\"decoration:dim_inactive\",\"decoration:dim_strength\",\"animations:enabled\",\"input:follow_mouse\",\"misc:vrr\",\"input:repeat_rate\",\"input:repeat_delay\",\"input:numlock_by_default\",\"input:kb_layout\",\"input:kb_options\",\"input:sensitivity\",\"input:accel_profile\",\"input:natural_scroll\",\"input:touchpad:tap-to-click\",\"input:touchpad:natural_scroll\",\"input:touchpad:disable_while_typing\"]\n" +
            "for opt in opts:\n" +
            "    d = run([\"hyprctl\", \"-j\", \"getoption\", opt])\n" +
            "    if isinstance(d, dict):\n" +
            "        v = \"\"\n" +
            "        for field in (\"int\", \"float\", \"bool\", \"str\", \"css\", \"custom\"):\n" +
            "            if field in d:\n" +
            "                val = d[field]\n" +
            "                v = (\"true\" if val else \"false\") if isinstance(val, bool) else (\"\" if val == \"[[EMPTY]]\" else val)\n" +
            "                break\n" +
            "        print(f\"HYPR_{opt}={v}\")\n" +
            "' 2>/dev/null; " +
            "fi"
        ]
        stdout: SplitParser {
            onRead: line => {
                const idx = line.indexOf("=");
                if (idx <= 0)
                    return;
                const k = line.slice(0, idx).trim();
                const v = line.slice(idx + 1).trim();
                if (k === "BRIGHT") {
                    const bp = v.split(",");
                    if (bp.length >= 2) {
                        backend._brightnessDevice = bp[0];
                        const pct = parseFloat(bp[1].replace("%", ""));
                        if (Number.isFinite(pct)) {
                            backend.brightnessAvailable = true;
                            backend.brightnessValue = Math.max(0.02, Math.min(1.0, pct / 100.0));
                        }
                    }
                } else if (k === "HOST" && v) {
                    backend.sysHostname = v;
                } else if (k === "KERNEL" && v) {
                    backend.sysKernel = v;
                } else if (k === "OS" && v) {
                    backend.sysOsName = v;
                } else if (k === "CPU" && v) {
                    backend.sysCpu = v;
                } else if (k === "GPU" && v) {
                    backend.sysGpu = v;
                } else if (k === "UPT" && v) {
                    backend.sysUptime = v;
                } else if (k === "LOCALE" && v) {
                    backend.sysLocale = v;
                } else if (k === "MEM" && v) {
                    backend.sysMemory = v;
                } else if (k === "DROOT" && v) {
                    backend.sysDiskRoot = v;
                } else if (k === "DHOME" && v) {
                    backend.sysDiskHome = v;
                } else if (k === "GW" && v) {
                    backend.netGateway = v;
                } else if (k === "DNS" && v) {
                    backend.netDns = v;
                } else if (k === "BRW" && v) {
                    backend.defaultBrowser = v;
                } else if (k === "FMGR" && v) {
                    backend.defaultFileManager = v;
                } else if (k === "HYPRIDLE") {
                    backend.hypridleRunning = (v === "1");
                } else if (k === "NIGHTLIGHT") {
                    backend.nightLightEnabled = (v === "1");
                } else if (k === "NIGHTLIGHTCMD") {
                    const m = v.match(/-t\s+(\d{4})/);
                    if (m && m[1])
                        backend.nightLightTemp = parseInt(m[1], 10);
                } else if (k === "CAFFEINE") {
                    backend.caffeineEnabled = (v === "1");
                } else if (k === "PPD") {
                    backend.powerProfilesAvailable = (v === "1");
                } else if (k === "IP" && v) {
                    backend.localIpAddress = v;
                } else if (k === "TZ" && v) {
                    backend.systemTimezone = v;
                } else if (k === "NTP") {
                    backend.ntpEnabled = (v === "yes" || v === "true");
                } else if (k === "MONITORS" && v.startsWith("[")) {
                    try {
                        backend.hyprMonitors = JSON.parse(v);
                    } catch (e) {}
                } else if (k === "BINDS" && v.startsWith("[")) {
                    try {
                        backend.hyprBinds = JSON.parse(v);
                    } catch (e) {}
                } else if (k === "HYPR_general:gaps_in" && v !== "") {
                    const n = parseInt(v.split(/\s+/)[0], 10);
                    if (Number.isFinite(n)) backend.hyprGapsIn = n;
                } else if (k === "HYPR_general:gaps_out" && v !== "") {
                    const n = parseInt(v.split(/\s+/)[0], 10);
                    if (Number.isFinite(n)) backend.hyprGapsOut = n;
                } else if (k === "HYPR_general:border_size" && v !== "") {
                    const n = parseInt(v, 10);
                    if (Number.isFinite(n)) backend.hyprBorderSize = n;
                } else if (k === "HYPR_general:layout" && v !== "") {
                    backend.hyprLayout = v;
                } else if (k === "HYPR_decoration:rounding" && v !== "") {
                    const n = parseInt(v, 10);
                    if (Number.isFinite(n)) backend.hyprRounding = n;
                } else if (k === "HYPR_decoration:blur:enabled" && v !== "") {
                    backend.hyprBlurEnabled = (parseInt(v, 10) === 1 || v === "true");
                } else if (k === "HYPR_animations:enabled" && v !== "") {
                    backend.hyprAnimEnabled = (parseInt(v, 10) === 1 || v === "true");
                } else if (k === "HYPR_input:follow_mouse" && v !== "") {
                    const n = parseInt(v, 10);
                    if (Number.isFinite(n)) backend.hyprFollowMouse = n;
                } else if (k === "HYPR_misc:vrr" && v !== "") {
                    const n = parseInt(v, 10);
                    if (Number.isFinite(n)) backend.hyprVrr = n;
                } else if (k === "HYPR_input:repeat_rate" && v !== "") {
                    const n = parseInt(v, 10);
                    if (Number.isFinite(n)) backend.hyprRepeatRate = n;
                } else if (k === "HYPR_input:repeat_delay" && v !== "") {
                    const n = parseInt(v, 10);
                    if (Number.isFinite(n)) backend.hyprRepeatDelay = n;
                } else if (k === "HYPR_input:numlock_by_default" && v !== "") {
                    backend.hyprNumlockDefault = (parseInt(v, 10) === 1 || v === "true");
                } else if (k === "HYPR_input:kb_layout") {
                    const clean = backend._normalizeHyprStr(v);
                    if (clean !== "")
                        backend.hyprKbLayout = clean;
                } else if (k === "HYPR_input:kb_options") {
                    backend.hyprKbOptions = backend._normalizeHyprStr(v);
                } else if (k === "HYPR_input:sensitivity" && v !== "") {
                    const f = parseFloat(v);
                    if (Number.isFinite(f)) backend.hyprSensitivity = f;
                } else if (k === "HYPR_input:accel_profile") {
                    const clean = backend._normalizeHyprStr(v);
                    backend.hyprAccelProfile = clean || "adaptive";
                } else if (k === "HYPR_input:natural_scroll" && v !== "") {
                    backend.hyprNaturalScroll = (parseInt(v, 10) === 1 || v === "true");
                } else if (k === "HYPR_input:touchpad:tap-to-click" && v !== "") {
                    backend.hyprTouchpadTap = (parseInt(v, 10) === 1 || v === "true");
                } else if (k === "HYPR_input:touchpad:natural_scroll" && v !== "") {
                    backend.hyprTouchpadNaturalScroll = (parseInt(v, 10) === 1 || v === "true");
                } else if (k === "HYPR_input:touchpad:disable_while_typing" && v !== "") {
                    backend.hyprTouchpadDisableWhileTyping = (parseInt(v, 10) === 1 || v === "true");
                } else if (k === "HYPR_general:resize_on_border" && v !== "") {
                    backend.hyprResizeOnBorder = (parseInt(v, 10) === 1 || v === "true");
                } else if (k === "HYPR_decoration:dim_inactive" && v !== "") {
                    backend.hyprDimInactive = (parseInt(v, 10) === 1 || v === "true");
                } else if (k === "HYPR_decoration:dim_strength" && v !== "") {
                    const f = parseFloat(v);
                    if (Number.isFinite(f)) backend.hyprDimStrength = f;
                }
            }
        }
    }

    property Process _brightnessSetProc: Process {
        id: brightnessSetProc
        onExited: code => {
            if (backend._pendingBrightnessPct >= 0) {
                const next = backend._pendingBrightnessPct;
                backend._pendingBrightnessPct = -1;
                backend._applyBrightnessPct(next);
            } else if (code !== 0) {
                backend.refreshSystemInfo();
            }
        }
    }

    property Process _actionProc: Process {
        id: actionProc
        onExited: code => {
            const shouldRefresh = backend._currentRefreshAfter || (code !== 0);
            backend._currentRefreshAfter = false;
            if (shouldRefresh)
                backend.refreshSystemInfo();
            backend._drainQueue();
        }
    }
}
