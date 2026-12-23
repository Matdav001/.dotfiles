import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.Mpris
import ".."

Rectangle {
    id: root

    color: Theme.color.surface

    Behavior on color {
        ColorAnim { speed: "short" }
    }

    property int activeCategory: 0

    // Live hardware brightness state (synced via brightnessctl)
    property bool brightnessAvailable: false
    property real brightnessValue: 0.75

    // Network Wi-Fi password prompt & IP info
    property var pendingWifiNetwork: null
    property string wifiPasswordInput: ""
    property string localIpAddress: "—"

    // Hyprland live state (queried via hyprctl)
    property var hyprMonitors: []
    property var hyprBinds: []
    property string bindSearchQuery: ""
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
    property string netGateway: "—"
    property string netDns: "—"
    property string defaultBrowser: "—"
    property string defaultFileManager: "—"
    property bool hypridleRunning: false
    property bool caffeineEnabled: false

    readonly property var categories: [
        { id: "appearance", label: "Appearance", icon: "palette" },
        { id: "displays", label: "Displays", icon: "desktop_windows" },
        { id: "input", label: "Input", icon: "keyboard_command_key" },
        { id: "hyprland", label: "Hyprland & Binds", icon: "layers" },
        { id: "network", label: "Network & Wi-Fi", icon: "wifi" },
        { id: "bluetooth", label: "Bluetooth", icon: "bluetooth" },
        { id: "sound", label: "Sound", icon: "volume_up" },
        { id: "notifications", label: "Notifications", icon: "notifications" },
        { id: "power", label: "Power & Battery", icon: "bolt" },
        { id: "system", label: "System & Time", icon: "info" }
    ]

    // Track default PipeWire sink/source reactively
    readonly property PwNode defaultSink: Pipewire.defaultAudioSink
    readonly property PwNode defaultSource: Pipewire.defaultAudioSource

    PwObjectTracker {
        objects: [root.defaultSink, root.defaultSource]
    }

    // Helper: first available WifiDevice / WiredDevice from Networking.devices
    readonly property var wifiDevice: {
        const list = Networking.devices ? Networking.devices.values : null;
        if (!list)
            return null;
        for (let i = 0; i < list.length; ++i) {
            if (list[i] && list[i].type === DeviceType.Wifi)
                return list[i];
        }
        return null;
    }

    readonly property var wiredDevice: {
        const list = Networking.devices ? Networking.devices.values : null;
        if (!list)
            return null;
        for (let i = 0; i < list.length; ++i) {
            if (list[i] && list[i].type === DeviceType.Wired)
                return list[i];
        }
        return null;
    }

    readonly property var btAdapter: Bluetooth.defaultAdapter

    property var _pendingActionCmd: null
    property int _pendingBrightnessPct: -1

    function runAction(cmd) {
        if (actionProc.running) {
            root._pendingActionCmd = cmd;
            return;
        }
        actionProc.command = cmd;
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
        root.runAction(["hyprctl", "eval", "hl.config({ [" + JSON.stringify(luaKey) + "] = " + luaVal + " })"]);
    }

    function setMonitorConfig(mon, newScale, newTransform) {
        if (!mon)
            return;
        const sc = newScale !== undefined ? newScale : (mon.scale || 1.0);
        const tr = newTransform !== undefined ? newTransform : (mon.transform || 0);
        const mode = mon.width + "x" + mon.height + "@" + Math.round(mon.refreshRate);
        const pos = mon.x + "x" + mon.y;
        const lua = "hl.monitor({ output = " + JSON.stringify(mon.name)
            + ", mode = " + JSON.stringify(mode)
            + ", position = " + JSON.stringify(pos)
            + ", scale = " + Number(sc)
            + ", transform = " + Math.round(Number(tr)) + " })";
        root.runAction(["hyprctl", "eval", lua]);
        refreshTimer.restart();
    }

    function formatModMask(mask) {
        let mods = [];
        if (mask & 64) mods.push("SUPER");
        if (mask & 8)  mods.push("ALT");
        if (mask & 4)  mods.push("CTRL");
        if (mask & 1)  mods.push("SHIFT");
        return mods.join(" + ");
    }

    function formatKeyCombo(mask, key) {
        const mod = root.formatModMask(mask || 0);
        const k = key || "";
        if (mod && k)
            return mod + " + " + k;
        return mod || k;
    }

    function _applyBrightnessPct(pct) {
        if (brightnessSetProc.running) {
            root._pendingBrightnessPct = pct;
            return;
        }
        brightnessSetProc.command = ["brightnessctl", "-c", "backlight", "-q", "set", pct + "%"];
        brightnessSetProc.running = true;
    }

    function setBrightness(normVal) {
        if (!root.brightnessAvailable)
            return;
        const clamped = Math.max(0.02, Math.min(1.0, normVal));
        root.brightnessValue = clamped;
        root._applyBrightnessPct(Math.round(clamped * 100));
    }

    function refreshSystemInfo() {
        if (!sysQueryProc.running)
            sysQueryProc.running = true;
    }

    Timer {
        id: refreshTimer
        interval: 250
        repeat: false
        onTriggered: root.refreshSystemInfo()
    }

    // Single lightweight query for Hyprland, Brightness, Network IP, Time, and System info
    Process {
        id: sysQueryProc
        running: true
        command: [
            "sh", "-c",
            "command -v brightnessctl >/dev/null 2>&1 && brightnessctl -c backlight -m 2>/dev/null | awk -F, '$2==\"backlight\"{print \"BRIGHT=\" $4}'; " +
            "echo \"HOST=$(hostname 2>/dev/null || echo unknown)\"; " +
            "echo \"KERNEL=$(uname -r 2>/dev/null || echo unknown)\"; " +
            "OS=$(grep -m1 '^PRETTY_NAME=' /etc/os-release 2>/dev/null | cut -d= -f2- | tr -d '\"'); echo \"OS=${OS:-Linux}\"; " +
            "CPU=$(grep -m1 'model name' /proc/cpuinfo 2>/dev/null | cut -d: -f2- | xargs); echo \"CPU=${CPU:-unknown}\"; " +
            "GPU=$(command -v lspci >/dev/null 2>&1 && lspci 2>/dev/null | grep -iE 'vga|3d|display' | head -n1 | cut -d: -f3- | xargs); echo \"GPU=${GPU:-—}\"; " +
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
            "if pgrep -x hyprsunset >/dev/null 2>&1; then echo \"NIGHTLIGHT=1\"; else echo \"NIGHTLIGHT=0\"; fi; " +
            "if pgrep -f '^systemd-inhibit .*quickshell-awake' >/dev/null 2>&1; then echo \"CAFFEINE=1\"; else echo \"CAFFEINE=0\"; fi; " +
            "IP=$(ip -4 -o addr show scope global 2>/dev/null | awk '{print $4}' | head -n1); echo \"IP=${IP:-Disconnected}\"; " +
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
            "    print(\"BINDS=\" + json.dumps(b[:80]))\n" +
            "opts = [\"general:gaps_in\",\"general:gaps_out\",\"general:border_size\",\"general:layout\",\"general:resize_on_border\",\"decoration:rounding\",\"decoration:blur:enabled\",\"decoration:dim_inactive\",\"decoration:dim_strength\",\"animations:enabled\",\"input:follow_mouse\",\"misc:vrr\",\"input:repeat_rate\",\"input:repeat_delay\",\"input:numlock_by_default\",\"input:kb_layout\",\"input:kb_options\",\"input:sensitivity\",\"input:accel_profile\",\"input:natural_scroll\",\"input:touchpad:tap-to-click\",\"input:touchpad:natural_scroll\",\"input:touchpad:disable_while_typing\"]\n" +
            "for opt in opts:\n" +
            "    d = run([\"hyprctl\", \"-j\", \"getoption\", opt])\n" +
            "    if isinstance(d, dict):\n" +
            "        v = \"\"\n" +
            "        for field in (\"int\", \"float\", \"bool\", \"str\", \"css\", \"custom\"):\n" +
            "            if field in d:\n" +
            "                val = d[field]\n" +
            "                v = (\"true\" if val else \"false\") if isinstance(val, bool) else val\n" +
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
                    const pct = parseFloat(v.replace("%", ""));
                    if (!isNaN(pct)) {
                        root.brightnessAvailable = true;
                        root.brightnessValue = Math.max(0.02, Math.min(1.0, pct / 100.0));
                    }
                } else if (k === "HOST" && v) {
                    root.sysHostname = v;
                } else if (k === "KERNEL" && v) {
                    root.sysKernel = v;
                } else if (k === "OS" && v) {
                    root.sysOsName = v;
                } else if (k === "CPU" && v) {
                    root.sysCpu = v;
                } else if (k === "GPU" && v) {
                    root.sysGpu = v;
                } else if (k === "UPT" && v) {
                    root.sysUptime = v;
                } else if (k === "LOCALE" && v) {
                    root.sysLocale = v;
                } else if (k === "MEM" && v) {
                    root.sysMemory = v;
                } else if (k === "DROOT" && v) {
                    root.sysDiskRoot = v;
                } else if (k === "DHOME" && v) {
                    root.sysDiskHome = v;
                } else if (k === "GW" && v) {
                    root.netGateway = v;
                } else if (k === "DNS" && v) {
                    root.netDns = v;
                } else if (k === "BRW" && v) {
                    root.defaultBrowser = v;
                } else if (k === "FMGR" && v) {
                    root.defaultFileManager = v;
                } else if (k === "HYPRIDLE") {
                    root.hypridleRunning = (v === "1");
                } else if (k === "NIGHTLIGHT") {
                    root.nightLightEnabled = (v === "1");
                } else if (k === "CAFFEINE") {
                    root.caffeineEnabled = (v === "1");
                } else if (k === "IP" && v) {
                    root.localIpAddress = v;
                } else if (k === "TZ" && v) {
                    root.systemTimezone = v;
                } else if (k === "NTP") {
                    root.ntpEnabled = (v === "yes" || v === "true");
                } else if (k === "MONITORS" && v.startsWith("[")) {
                    try {
                        root.hyprMonitors = JSON.parse(v);
                    } catch (e) {}
                } else if (k === "BINDS" && v.startsWith("[")) {
                    try {
                        root.hyprBinds = JSON.parse(v);
                    } catch (e) {}
                } else if (k === "HYPR_general:gaps_in" && v !== "") {
                    const parts = v.split(/\s+/);
                    const n = parseInt(parts[0]);
                    if (!isNaN(n)) root.hyprGapsIn = n;
                } else if (k === "HYPR_general:gaps_out" && v !== "") {
                    const parts = v.split(/\s+/);
                    const n = parseInt(parts[0]);
                    if (!isNaN(n)) root.hyprGapsOut = n;
                } else if (k === "HYPR_general:border_size" && v !== "") {
                    const n = parseInt(v);
                    if (!isNaN(n)) root.hyprBorderSize = n;
                } else if (k === "HYPR_general:layout" && v !== "") {
                    root.hyprLayout = v;
                } else if (k === "HYPR_decoration:rounding" && v !== "") {
                    const n = parseInt(v);
                    if (!isNaN(n)) root.hyprRounding = n;
                } else if (k === "HYPR_decoration:blur:enabled" && v !== "") {
                    root.hyprBlurEnabled = (parseInt(v) === 1 || v === "true");
                } else if (k === "HYPR_animations:enabled" && v !== "") {
                    root.hyprAnimEnabled = (parseInt(v) === 1 || v === "true");
                } else if (k === "HYPR_input:follow_mouse" && v !== "") {
                    const n = parseInt(v);
                    if (!isNaN(n)) root.hyprFollowMouse = n;
                } else if (k === "HYPR_misc:vrr" && v !== "") {
                    const n = parseInt(v);
                    if (!isNaN(n)) root.hyprVrr = n;
                } else if (k === "HYPR_input:repeat_rate" && v !== "") {
                    const n = parseInt(v);
                    if (!isNaN(n)) root.hyprRepeatRate = n;
                } else if (k === "HYPR_input:repeat_delay" && v !== "") {
                    const n = parseInt(v);
                    if (!isNaN(n)) root.hyprRepeatDelay = n;
                } else if (k === "HYPR_input:numlock_by_default" && v !== "") {
                    root.hyprNumlockDefault = (parseInt(v) === 1 || v === "true");
                } else if (k === "HYPR_input:kb_layout" && v !== "") {
                    root.hyprKbLayout = v;
                } else if (k === "HYPR_input:kb_options") {
                    root.hyprKbOptions = v;
                } else if (k === "HYPR_input:sensitivity" && v !== "") {
                    const f = parseFloat(v);
                    if (!isNaN(f)) root.hyprSensitivity = f;
                } else if (k === "HYPR_input:accel_profile" && v !== "") {
                    root.hyprAccelProfile = v;
                } else if (k === "HYPR_input:natural_scroll" && v !== "") {
                    root.hyprNaturalScroll = (parseInt(v) === 1 || v === "true");
                } else if (k === "HYPR_input:touchpad:tap-to-click" && v !== "") {
                    root.hyprTouchpadTap = (parseInt(v) === 1 || v === "true");
                } else if (k === "HYPR_input:touchpad:natural_scroll" && v !== "") {
                    root.hyprTouchpadNaturalScroll = (parseInt(v) === 1 || v === "true");
                } else if (k === "HYPR_input:touchpad:disable_while_typing" && v !== "") {
                    root.hyprTouchpadDisableWhileTyping = (parseInt(v) === 1 || v === "true");
                } else if (k === "HYPR_general:resize_on_border" && v !== "") {
                    root.hyprResizeOnBorder = (parseInt(v) === 1 || v === "true");
                } else if (k === "HYPR_decoration:dim_inactive" && v !== "") {
                    root.hyprDimInactive = (parseInt(v) === 1 || v === "true");
                } else if (k === "HYPR_decoration:dim_strength" && v !== "") {
                    const f = parseFloat(v);
                    if (!isNaN(f)) root.hyprDimStrength = f;
                }
            }
        }
    }

    Process {
        id: brightnessSetProc
        onExited: {
            if (root._pendingBrightnessPct >= 0) {
                const next = root._pendingBrightnessPct;
                root._pendingBrightnessPct = -1;
                root._applyBrightnessPct(next);
            }
        }
    }
    Process {
        id: actionProc
        onExited: {
            if (root._pendingActionCmd) {
                const next = root._pendingActionCmd;
                root._pendingActionCmd = null;
                root.runAction(next);
            }
        }
    }

    Process {
        id: nmConnectProc
        onExited: {
            root.pendingWifiNetwork = null;
            root.wifiPasswordInput = "";
            refreshTimer.restart();
        }
    }

    // Reusable M3 card container (static Rectangle avoids ExpressiveSurface corner-morph on first tab show)
    component SettingCard: Rectangle {
        default property alias content: cardColumn.data
        property string title: ""

        Layout.fillWidth: true
        Layout.alignment: Qt.AlignTop
        implicitHeight: cardColumn.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.shape.large
        color: Theme.color.surfaceContainerLow
        border.color: Theme.withAlpha(Theme.color.outlineVariant, 0.45)
        border.width: 1

        ColumnLayout {
            id: cardColumn
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: Theme.spacing.lg
            spacing: Theme.spacing.md

            Text {
                visible: title !== ""
                text: title
                color: Theme.color.primary
                font.family: Theme.typography.labelLarge.family
                font.pixelSize: Theme.typography.labelLarge.size
                font.weight: Font.Bold
            }
        }
    }

    // Reusable toggle setting row
    component ToggleRow: RowLayout {
        property string title: ""
        property string subtitle: ""
        property string settingKey: ""
        property bool checkedValue: false
        property bool controlEnabled: true
        signal switchToggled(bool newState)

        Layout.fillWidth: true
        spacing: Theme.spacing.md

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            Text {
                Layout.fillWidth: true
                text: title
                color: Theme.color.onSurface
                font.family: Theme.typography.bodyMedium.family
                font.pixelSize: Theme.typography.bodyMedium.size
                font.weight: Font.Medium
            }

            Text {
                Layout.fillWidth: true
                visible: subtitle !== ""
                text: subtitle
                wrapMode: Text.Wrap
                color: Theme.color.onSurfaceVariant
                font.family: Theme.typography.bodySmall.family
                font.pixelSize: Theme.typography.bodySmall.size
            }
        }

        ExpressiveSwitch {
            Layout.alignment: Qt.AlignVCenter
            enabled: controlEnabled
            checked: checkedValue
            onToggled: newState => {
                if (settingKey !== "")
                    ConfigService.setSetting(settingKey, newState);
                switchToggled(newState);
            }
        }
    }

    // Reusable slider setting row
    component SliderRow: ColumnLayout {
        property string title: ""
        property string subtitle: ""
        property string settingKey: ""
        property real fromValue: 0
        property real toValue: 100
        property real currentValue: 0
        property string unitSuffix: ""
        property real stepSize: 1
        property bool controlEnabled: true
        property int decimals: 0
        signal valueChangedByUser(real newValue)

        Layout.fillWidth: true
        spacing: Theme.spacing.xs

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.sm

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: title
                    color: Theme.color.onSurface
                    font.family: Theme.typography.bodyMedium.family
                    font.pixelSize: Theme.typography.bodyMedium.size
                    font.weight: Font.Medium
                }

                Text {
                    Layout.fillWidth: true
                    visible: subtitle !== ""
                    text: subtitle
                    wrapMode: Text.Wrap
                    color: Theme.color.onSurfaceVariant
                    font.family: Theme.typography.bodySmall.family
                    font.pixelSize: Theme.typography.bodySmall.size
                }
            }

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitHeight: 24
                implicitWidth: valueBadge.implicitWidth + 14
                radius: Theme.shape.full
                color: Theme.color.secondaryContainer

                Text {
                    id: valueBadge
                    anchors.centerIn: parent
                    text: (decimals > 0 ? currentValue.toFixed(decimals) : Math.round(currentValue)) + unitSuffix
                    color: Theme.color.onSecondaryContainer
                    font.family: Theme.typography.labelMedium.family
                    font.pixelSize: Theme.typography.labelMedium.size
                    font.weight: Font.Bold
                    font.features: Theme.typography.tabularNums
                }
            }
        }

        ExpressiveSlider {
            Layout.fillWidth: true
            enabled: controlEnabled
            from: fromValue
            to: toValue
            value: currentValue
            onMoved: newValue => {
                const factor = Math.pow(10, decimals);
                const stepped = Math.round((Math.round(newValue / stepSize) * stepSize) * factor) / factor;
                if (settingKey !== "")
                    ConfigService.setSetting(settingKey, stepped);
                valueChangedByUser(stepped);
            }
        }
    }

    // Reusable text input row
    component TextInputRow: ColumnLayout {
        property string title: ""
        property string subtitle: ""
        property string placeholder: ""
        property string settingKey: ""
        property string currentValue: ""

        Layout.fillWidth: true
        spacing: Theme.spacing.xs

        Text {
            Layout.fillWidth: true
            text: title
            color: Theme.color.onSurface
            font.family: Theme.typography.bodyMedium.family
            font.pixelSize: Theme.typography.bodyMedium.size
            font.weight: Font.Medium
        }

        Text {
            Layout.fillWidth: true
            visible: subtitle !== ""
            text: subtitle
            wrapMode: Text.Wrap
            color: Theme.color.onSurfaceVariant
            font.family: Theme.typography.bodySmall.family
            font.pixelSize: Theme.typography.bodySmall.size
        }

        ExpressiveSurface {
            Layout.fillWidth: true
            implicitHeight: 40
            baseRadius: Theme.shape.medium
            surfaceColor: Theme.color.surfaceContainerHigh
            outlineColor: fieldInput.activeFocus ? Theme.color.primary : Theme.withAlpha(Theme.color.outlineVariant, 0.55)
            outlineWidth: fieldInput.activeFocus ? 2 : 1

            TextInput {
                id: fieldInput
                anchors.fill: parent
                anchors.leftMargin: Theme.spacing.md
                anchors.rightMargin: Theme.spacing.md
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.color.onSurface
                selectionColor: Theme.color.primaryContainer
                selectedTextColor: Theme.color.onPrimaryContainer
                font.family: Theme.typography.bodyMedium.family
                font.pixelSize: Theme.typography.bodyMedium.size
                clip: true

                Component.onCompleted: text = currentValue
                onEditingFinished: ConfigService.setSetting(settingKey, text.trim())

                Connections {
                    target: fieldInput.parent.parent
                    function onCurrentValueChanged() {
                        if (!fieldInput.activeFocus && fieldInput.text !== currentValue)
                            fieldInput.text = currentValue;
                    }
                }

                Text {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    visible: !fieldInput.text && !fieldInput.activeFocus
                    text: placeholder
                    color: Theme.color.onSurfaceVariant
                    font: fieldInput.font
                    elide: Text.ElideRight
                }
            }
        }
    }

    // Reusable info key-value row
    component InfoRow: RowLayout {
        property string label: ""
        property string valueText: ""

        Layout.fillWidth: true
        spacing: Theme.spacing.md

        Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: label
            color: Theme.color.onSurfaceVariant
            font.family: Theme.typography.bodyMedium.family
            font.pixelSize: Theme.typography.bodyMedium.size
        }

        Text {
            Layout.maximumWidth: parent.width * 0.6
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideRight
            text: valueText
            color: Theme.color.onSurface
            font.family: Theme.typography.labelLarge.family
            font.pixelSize: Theme.typography.labelLarge.size
            font.weight: Font.Medium
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // Left Sidebar Navigation
        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: 224
            color: Theme.color.surfaceContainerLow

            Behavior on color {
                ColorAnim { speed: "short" }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.spacing.md
                spacing: Theme.spacing.xs

                RowLayout {
                    Layout.fillWidth: true
                    Layout.bottomMargin: Theme.spacing.md
                    spacing: Theme.spacing.sm

                    Rectangle {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: 34
                        implicitHeight: 34
                        radius: Theme.shape.medium
                        color: Theme.color.primaryContainer

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: "tune"
                            iconSize: 18
                            fill: 1.0
                            color: Theme.color.onPrimaryContainer
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 0

                        Text {
                            text: "Shell Settings"
                            color: Theme.color.onSurface
                            font.family: Theme.typography.titleSmall.family
                            font.pixelSize: Theme.typography.titleSmall.size
                            font.weight: Font.Bold
                        }

                        Text {
                            text: "System & Appearance"
                            color: Theme.color.onSurfaceVariant
                            font.family: Theme.typography.labelSmall.family
                            font.pixelSize: Theme.typography.labelSmall.size
                        }
                    }
                }

                Repeater {
                    model: root.categories

                    delegate: ExpressiveSurface {
                        id: navItem
                        required property var modelData
                        required property int index

                        readonly property bool isCurrent: root.activeCategory === navItem.index

                        Layout.fillWidth: true
                        implicitHeight: 40
                        interactive: true
                        active: isCurrent
                        baseRadius: Theme.shape.full
                        activeRadius: Theme.shape.full
                        pressedRadius: Theme.shape.medium
                        surfaceColor: isCurrent ? Theme.color.secondaryContainer : "transparent"
                        stateColor: isCurrent ? Theme.color.onSecondaryContainer : Theme.color.onSurface

                        onClicked: root.activeCategory = navItem.index

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.spacing.md
                            anchors.rightMargin: Theme.spacing.md
                            spacing: Theme.spacing.sm

                            MaterialSymbol {
                                Layout.alignment: Qt.AlignVCenter
                                icon: navItem.modelData.icon
                                iconSize: 18
                                fill: navItem.isCurrent ? 1.0 : 0.0
                                color: navItem.isCurrent ? Theme.color.onSecondaryContainer : Theme.color.onSurfaceVariant
                            }

                            Text {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                verticalAlignment: Text.AlignVCenter
                                text: navItem.modelData.label
                                color: navItem.isCurrent ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                                font.family: Theme.typography.labelLarge.family
                                font.pixelSize: Theme.typography.labelLarge.size
                                font.weight: navItem.isCurrent ? Font.Bold : Font.Medium
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                Text {
                    Layout.fillWidth: true
                    Layout.bottomMargin: Theme.spacing.xs
                    text: ConfigService.configPath
                    elide: Text.ElideMiddle
                    color: Theme.color.onSurfaceVariant
                    font.family: Theme.typography.labelSmall.family
                    font.pixelSize: 10
                }

                ExpressiveButton {
                    Layout.fillWidth: true
                    sizeSpec: "s"
                    variant: "outlined"
                    icon: "restart_alt"
                    text: "Reset Defaults"
                    onClicked: ConfigService.resetDefaults()
                }
            }
        }

        // Divider
        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            color: Theme.withAlpha(Theme.color.outlineVariant, 0.45)
        }

        // Right Content Area
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            Flickable {
                id: contentFlickable
                anchors.fill: parent
                contentWidth: width
                contentHeight: contentCol.implicitHeight + Theme.spacing.xl * 2
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                interactive: false

                property real _targetScrollY: 0
                readonly property real _maxScrollY: Math.max(0, contentHeight - height)

                // Firefox-like exponential ease-out glide synced to display refresh rate
                FrameAnimation {
                    running: !vScrollBar.pressed && Math.abs(contentFlickable._targetScrollY - contentFlickable.contentY) >= 0.4
                    onTriggered: {
                        const target = Math.max(0, Math.min(contentFlickable._maxScrollY, contentFlickable._targetScrollY));
                        const diff = target - contentFlickable.contentY;
                        if (Math.abs(diff) < 0.4) {
                            contentFlickable.contentY = target;
                            contentFlickable._targetScrollY = target;
                        } else {
                            const alpha = 1.0 - Math.exp(-Math.min(frameTime, 0.05) * 18.0);
                            contentFlickable.contentY += diff * alpha;
                        }
                    }
                }

                Connections {
                    target: root
                    function onActiveCategoryChanged() {
                        contentFlickable._targetScrollY = 0;
                        contentFlickable.contentY = 0;
                    }
                }

                // Viewport wheel catcher behind contentCol: sliders handle wheel first, everything else scrolls smoothly
                MouseArea {
                    x: 0
                    y: contentFlickable.contentY
                    width: contentFlickable.width
                    height: contentFlickable.height
                    z: -1
                    acceptedButtons: Qt.NoButton
                    onWheel: wheel => {
                        const maxY = contentFlickable._maxScrollY;
                        if (maxY <= 0) {
                            wheel.accepted = true;
                            return;
                        }

                        const base = Math.max(0, Math.min(maxY, contentFlickable._targetScrollY));
                        let step = 0;
                        if (wheel.angleDelta && wheel.angleDelta.y !== 0) {
                            step = (wheel.angleDelta.y / 120.0) * 140;
                        } else if (wheel.pixelDelta && wheel.pixelDelta.y !== 0) {
                            step = wheel.pixelDelta.y * 2.0;
                        }
                        if (step !== 0) {
                            contentFlickable._targetScrollY = Math.max(0, Math.min(maxY, base - step));
                        }
                        wheel.accepted = true;
                    }
                }

                ScrollBar.vertical: ScrollBar {
                    id: vScrollBar
                    policy: ScrollBar.AsNeeded
                    width: 10
                    padding: 2
                    z: 20

                    onPositionChanged: {
                        if (pressed)
                            contentFlickable._targetScrollY = contentFlickable.contentY;
                    }

                    background: Item {
                        implicitWidth: 10
                    }

                    contentItem: Rectangle {
                        implicitWidth: 6
                        radius: 3
                        color: vScrollBar.pressed
                            ? Theme.color.primary
                            : (vScrollBar.hovered ? Theme.withAlpha(Theme.color.onSurfaceVariant, 0.65) : Theme.withAlpha(Theme.color.onSurfaceVariant, 0.35))

                        Behavior on color {
                            ColorAnim { speed: "short" }
                        }
                    }
                }

            ColumnLayout {
                id: contentCol
                anchors.top: parent.top
                anchors.topMargin: Theme.spacing.xl
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(760, Math.max(320, contentFlickable.width - Theme.spacing.xl * 2))
                spacing: Theme.spacing.md

                // Header for current category
                Text {
                    text: root.categories[root.activeCategory].label
                    color: Theme.color.onSurface
                    font.family: Theme.typography.headlineSmall.family
                    font.pixelSize: Theme.typography.headlineSmall.size
                    font.weight: Font.Bold
                }

                // =============================================================
                // 0: APPEARANCE (All Shell, Greeter & Hyprland Cosmetics)
                // =============================================================
                Loader {
                    Layout.fillWidth: true
                    active: root.activeCategory === 0
                    visible: active
                    sourceComponent: ColumnLayout {
                        spacing: Theme.spacing.md

                        SettingCard {
                            title: "Theme & Palette"

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spacing.sm

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: 2

                                    Text {
                                        text: "Color Mode"
                                        color: Theme.color.onSurface
                                        font.family: Theme.typography.bodyMedium.family
                                        font.pixelSize: Theme.typography.bodyMedium.size
                                        font.weight: Font.Medium
                                    }
                                    Text {
                                        text: "Applies across bar, overlays, and greeter"
                                        color: Theme.color.onSurfaceVariant
                                        font.family: Theme.typography.bodySmall.family
                                        font.pixelSize: Theme.typography.bodySmall.size
                                    }
                                }

                                ExpressiveButton {
                                    sizeSpec: "xs"
                                    icon: "dark_mode"
                                    text: "Dark"
                                    variant: ConfigService.themeMode === "dark" ? "filled" : "outlined"
                                    onClicked: ConfigService.setSetting("themeMode", "dark")
                                }

                                ExpressiveButton {
                                    sizeSpec: "xs"
                                    icon: "light_mode"
                                    text: "Light"
                                    variant: ConfigService.themeMode === "light" ? "filled" : "outlined"
                                    onClicked: ConfigService.setSetting("themeMode", "light")
                                }
                            }

                            TextInputRow {
                                title: "Matugen Palette JSON Path"
                                subtitle: "Leave empty to use ~/.cache/matugen/colors.json"
                                placeholder: "~/.cache/matugen/colors.json"
                                settingKey: "matugenPath"
                                currentValue: ConfigService.matugenPath
                            }

                            TextInputRow {
                                title: "Greeter Wallpaper Path"
                                subtitle: "Optional background image path for the login greeter"
                                placeholder: "/path/to/wallpaper.png"
                                settingKey: "greeterWallpaper"
                                currentValue: ConfigService.greeterWallpaper
                            }
                        }

                        SettingCard {
                            title: "Typography"

                            TextInputRow {
                                title: "UI Sans Font"
                                subtitle: "Used for labels, headings, and body text"
                                placeholder: "Adwaita Sans"
                                settingKey: "fontFamilySans"
                                currentValue: ConfigService.fontFamilySans
                            }

                            TextInputRow {
                                title: "Monospace Font"
                                subtitle: "Used for technical/code text"
                                placeholder: "JetBrainsMono Nerd Font"
                                settingKey: "fontFamilyMono"
                                currentValue: ConfigService.fontFamilyMono
                            }
                        }

                        SettingCard {
                            title: "Motion & Springs"

                            ToggleRow {
                                title: "Enable Shell Animations"
                                subtitle: "Master switch for all shell transitions and springs"
                                settingKey: "motionEnabled"
                                checkedValue: ConfigService.motionEnabled
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spacing.sm

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: 2

                                    Text {
                                        text: "Motion Scheme"
                                        color: Theme.color.onSurface
                                        font.family: Theme.typography.bodyMedium.family
                                        font.pixelSize: Theme.typography.bodyMedium.size
                                        font.weight: Font.Medium
                                    }
                                    Text {
                                        text: "Expressive adds subtle spring bounce; Standard is tighter"
                                        color: Theme.color.onSurfaceVariant
                                        font.family: Theme.typography.bodySmall.family
                                        font.pixelSize: Theme.typography.bodySmall.size
                                    }
                                }

                                ExpressiveButton {
                                    sizeSpec: "xs"
                                    text: "Expressive"
                                    variant: ConfigService.motionScheme === "expressive" ? "filled" : "outlined"
                                    onClicked: ConfigService.setSetting("motionScheme", "expressive")
                                }

                                ExpressiveButton {
                                    sizeSpec: "xs"
                                    text: "Standard"
                                    variant: ConfigService.motionScheme === "standard" ? "filled" : "outlined"
                                    onClicked: ConfigService.setSetting("motionScheme", "standard")
                                }
                            }
                        }

                        SettingCard {
                            title: "Top Bar Dimensions & Modules"

                            SliderRow {
                                title: "Bar Height"
                                subtitle: "Reserved height for the top bar"
                                settingKey: "barHeight"
                                fromValue: 32
                                toValue: 56
                                currentValue: ConfigService.barHeight
                                unitSuffix: " px"
                            }

                            SliderRow {
                                title: "Pill Height"
                                subtitle: "Height of individual bar pills"
                                settingKey: "pillHeight"
                                fromValue: 26
                                toValue: 44
                                currentValue: ConfigService.pillHeight
                                unitSuffix: " px"
                            }

                            SliderRow {
                                title: "Top Margin"
                                settingKey: "barMarginTop"
                                fromValue: 0
                                toValue: 20
                                currentValue: ConfigService.barMarginTop
                                unitSuffix: " px"
                            }

                            SliderRow {
                                title: "Horizontal Margin"
                                settingKey: "barMarginHorizontal"
                                fromValue: 0
                                toValue: 28
                                currentValue: ConfigService.barMarginHorizontal
                                unitSuffix: " px"
                            }

                            SliderRow {
                                title: "Workspace Count"
                                subtitle: "Default number of workspace indicators shown"
                                settingKey: "workspaceCount"
                                fromValue: 3
                                toValue: 12
                                currentValue: ConfigService.workspaceCount
                            }
                        }

                        SettingCard {
                            title: "Top Bar Layout & Modules"

                            // Live 3-zone bar preview
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: previewRow.implicitHeight + Theme.spacing.sm * 2
                                radius: Theme.shape.large
                                color: Theme.color.surfaceContainerHigh
                                border.width: 1
                                border.color: Theme.withAlpha(Theme.color.outlineVariant, 0.5)

                                RowLayout {
                                    id: previewRow
                                    anchors.fill: parent
                                    anchors.margins: Theme.spacing.sm
                                    spacing: Theme.spacing.sm

                                    Repeater {
                                        model: [
                                            { key: "left", label: "LEFT", align: Qt.AlignLeft },
                                            { key: "center", label: "CENTER", align: Qt.AlignHCenter },
                                            { key: "right", label: "RIGHT", align: Qt.AlignRight }
                                        ]

                                        delegate: Rectangle {
                                            required property var modelData
                                            readonly property var ids: (ConfigService.barModules && ConfigService.barModules[modelData.key])
                                                ? ConfigService.barModules[modelData.key]
                                                : []

                                            Layout.fillWidth: true
                                            Layout.preferredWidth: 1
                                            implicitHeight: zoneCol.implicitHeight + Theme.spacing.xs * 2
                                            radius: Theme.shape.medium
                                            color: Theme.color.surfaceContainerLow

                                            ColumnLayout {
                                                id: zoneCol
                                                anchors.fill: parent
                                                anchors.margins: Theme.spacing.xs
                                                spacing: 4

                                                Text {
                                                    Layout.fillWidth: true
                                                    horizontalAlignment: Text.AlignHCenter
                                                    text: modelData.label
                                                    color: Theme.color.onSurfaceVariant
                                                    font.family: Theme.typography.labelSmall.family
                                                    font.pixelSize: 10
                                                    font.weight: Font.Bold
                                                }

                                                Flow {
                                                    Layout.fillWidth: true
                                                    spacing: 4

                                                    Repeater {
                                                        model: ids

                                                        delegate: Rectangle {
                                                            required property string modelData
                                                            readonly property var meta: {
                                                                const list = ConfigService.availableBarModules;
                                                                for (let i = 0; i < list.length; ++i) {
                                                                    if (list[i].id === modelData)
                                                                        return list[i];
                                                                }
                                                                return { label: modelData, icon: "widgets" };
                                                            }

                                                            implicitHeight: 22
                                                            implicitWidth: chipInner.implicitWidth + 10
                                                            radius: Theme.shape.full
                                                            color: Theme.color.primaryContainer

                                                            RowLayout {
                                                                id: chipInner
                                                                anchors.centerIn: parent
                                                                spacing: 4

                                                                MaterialSymbol {
                                                                    icon: meta.icon
                                                                    iconSize: 12
                                                                    fill: 1.0
                                                                    color: Theme.color.onPrimaryContainer
                                                                }

                                                                Text {
                                                                    text: meta.label
                                                                    color: Theme.color.onPrimaryContainer
                                                                    font.family: Theme.typography.labelSmall.family
                                                                    font.pixelSize: 10
                                                                    font.weight: Font.Medium
                                                                }
                                                            }
                                                        }
                                                    }

                                                    Text {
                                                        visible: ids.length === 0
                                                        text: "Empty"
                                                        color: Theme.withAlpha(Theme.color.onSurfaceVariant, 0.6)
                                                        font.family: Theme.typography.labelSmall.family
                                                        font.pixelSize: 11
                                                        font.italic: true
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Per-module visibility, placement, and ordering controls
                            Repeater {
                                model: ConfigService.availableBarModules

                                delegate: ColumnLayout {
                                    id: moduleRow
                                    required property var modelData
                                    readonly property var modInfo: {
                                        // Depend on ConfigService.barModules so this re-evaluates reactively
                                        const _ = ConfigService.barModules;
                                        return ConfigService.moduleIndex(modelData.id);
                                    }
                                    readonly property string currentSection: modInfo.section
                                    readonly property int currentIndex: modInfo.index
                                    readonly property int sectionLength: (currentSection !== "" && ConfigService.barModules && ConfigService.barModules[currentSection])
                                        ? ConfigService.barModules[currentSection].length
                                        : 0

                                    Layout.fillWidth: true
                                    spacing: Theme.spacing.xs

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: Theme.spacing.sm

                                        MaterialSymbol {
                                            Layout.alignment: Qt.AlignVCenter
                                            icon: modelData.icon
                                            iconSize: 20
                                            fill: 1.0
                                            color: currentSection !== "" ? Theme.color.primary : Theme.color.onSurfaceVariant
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1

                                            Text {
                                                text: modelData.label
                                                color: Theme.color.onSurface
                                                font.family: Theme.typography.bodyMedium.family
                                                font.pixelSize: Theme.typography.bodyMedium.size
                                                font.weight: Font.Medium
                                            }

                                            Text {
                                                text: modelData.description
                                                color: Theme.color.onSurfaceVariant
                                                font.family: Theme.typography.bodySmall.family
                                                font.pixelSize: Theme.typography.bodySmall.size
                                                elide: Text.ElideRight
                                                Layout.fillWidth: true
                                            }
                                        }

                                        // Reorder within current section
                                        RowLayout {
                                            visible: currentSection !== ""
                                            spacing: 2

                                            ExpressiveIconButton {
                                                size: 28
                                                iconSize: 16
                                                sizeSpec: "xs"
                                                variant: "outlined"
                                                icon: "chevron_left"
                                                disabled: currentIndex <= 0
                                                onClicked: ConfigService.moveModule(modelData.id, -1)
                                            }

                                            ExpressiveIconButton {
                                                size: 28
                                                iconSize: 16
                                                sizeSpec: "xs"
                                                variant: "outlined"
                                                icon: "chevron_right"
                                                disabled: currentIndex < 0 || currentIndex >= sectionLength - 1
                                                onClicked: ConfigService.moveModule(modelData.id, 1)
                                            }
                                        }

                                        // Placement selector: Left / Center / Right / Hidden
                                        RowLayout {
                                            spacing: 4

                                            Repeater {
                                                model: [
                                                    { key: "left", label: "Left" },
                                                    { key: "center", label: "Center" },
                                                    { key: "right", label: "Right" },
                                                    { key: "", label: "Hidden" }
                                                ]

                                                delegate: ExpressiveButton {
                                                    required property var modelData
                                                    readonly property bool isSelected: currentSection === modelData.key
                                                    sizeSpec: "xs"
                                                    text: modelData.label
                                                    variant: isSelected ? "filled" : "outlined"
                                                    onClicked: ConfigService.setModuleSection(
                                                        moduleRow.modelData.id,
                                                        modelData.key
                                                    )
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true

                                Item { Layout.fillWidth: true }

                                ExpressiveButton {
                                    sizeSpec: "xs"
                                    variant: "tonal"
                                    icon: "restart_alt"
                                    text: "Reset Layout"
                                    onClicked: ConfigService.resetBarModules()
                                }
                            }
                        }

                        SettingCard {
                            title: "Clock, Status & OSD"

                            ToggleRow {
                                title: "24-Hour Format"
                                subtitle: "Use 24-hour time instead of AM/PM"
                                settingKey: "clockUse24Hour"
                                checkedValue: ConfigService.clockUse24Hour
                            }

                            ToggleRow {
                                title: "Show Seconds by Default"
                                subtitle: "Include seconds in the bar clock"
                                settingKey: "clockShowSeconds"
                                checkedValue: ConfigService.clockShowSeconds
                            }

                            ToggleRow {
                                title: "Show Unread Notification Badge"
                                subtitle: "Display unread count pill in the status bar"
                                settingKey: "showUnreadBadge"
                                checkedValue: ConfigService.showUnreadBadge
                            }

                            ToggleRow {
                                title: "Show Battery Percentage"
                                subtitle: "Display numeric percentage beside the battery icon"
                                settingKey: "showBatteryPercent"
                                checkedValue: ConfigService.showBatteryPercent
                            }

                            SliderRow {
                                title: "OSD Duration"
                                subtitle: "How long volume and brightness overlays stay visible"
                                settingKey: "osdTimeoutMs"
                                fromValue: 800
                                toValue: 4000
                                stepSize: 100
                                currentValue: ConfigService.osdTimeoutMs
                                unitSuffix: " ms"
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spacing.md

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    Text {
                                        text: "OSD Position"
                                        color: Theme.color.onSurface
                                        font.family: Theme.typography.bodyMedium.family
                                        font.pixelSize: Theme.typography.bodyMedium.size
                                        font.weight: Font.Medium
                                    }

                                    Text {
                                        text: "Screen placement for volume and brightness overlays"
                                        color: Theme.color.onSurfaceVariant
                                        font.family: Theme.typography.bodySmall.family
                                        font.pixelSize: Theme.typography.bodySmall.size
                                    }
                                }

                                RowLayout {
                                    spacing: 4

                                    Repeater {
                                        model: [
                                            { key: "bottom", label: "Bottom" },
                                            { key: "top", label: "Top" },
                                            { key: "top-right", label: "Top Right" }
                                        ]

                                        delegate: ExpressiveButton {
                                            required property var modelData
                                            sizeSpec: "xs"
                                            text: modelData.label
                                            variant: ConfigService.osdPosition === modelData.key ? "filled" : "outlined"
                                            onClicked: ConfigService.setSetting("osdPosition", modelData.key)
                                        }
                                    }
                                }
                            }

                            SliderRow {
                                title: "OSD Edge Margin"
                                subtitle: "Distance from the screen edge or top bar"
                                settingKey: "osdMargin"
                                fromValue: 4
                                toValue: 96
                                currentValue: ConfigService.osdMargin
                                unitSuffix: " px"
                            }
                        }

                        SettingCard {
                            title: "Hyprland Window Style (Live)"

                            SliderRow {
                                title: "Inner Gaps"
                                fromValue: 0
                                toValue: 24
                                currentValue: root.hyprGapsIn
                                unitSuffix: " px"
                                onValueChangedByUser: val => {
                                    root.hyprGapsIn = val;
                                    root.setHyprKeyword("general:gaps_in", val);
                                }
                            }

                            SliderRow {
                                title: "Outer Gaps"
                                fromValue: 0
                                toValue: 32
                                currentValue: root.hyprGapsOut
                                unitSuffix: " px"
                                onValueChangedByUser: val => {
                                    root.hyprGapsOut = val;
                                    root.setHyprKeyword("general:gaps_out", val);
                                }
                            }

                            SliderRow {
                                title: "Border Size"
                                fromValue: 0
                                toValue: 6
                                currentValue: root.hyprBorderSize
                                unitSuffix: " px"
                                onValueChangedByUser: val => {
                                    root.hyprBorderSize = val;
                                    root.setHyprKeyword("general:border_size", val);
                                }
                            }

                            SliderRow {
                                title: "Corner Rounding"
                                fromValue: 0
                                toValue: 24
                                currentValue: root.hyprRounding
                                unitSuffix: " px"
                                onValueChangedByUser: val => {
                                    root.hyprRounding = val;
                                    root.setHyprKeyword("decoration:rounding", val);
                                }
                            }

                            ToggleRow {
                                title: "Window Blur"
                                subtitle: "Enable Hyprland background blur"
                                checkedValue: root.hyprBlurEnabled
                                onSwitchToggled: newState => {
                                    root.hyprBlurEnabled = newState;
                                    root.setHyprKeyword("decoration:blur:enabled", newState ? 1 : 0);
                                }
                            }

                            ToggleRow {
                                title: "Compositor Animations"
                                subtitle: "Enable Hyprland window & workspace animations"
                                checkedValue: root.hyprAnimEnabled
                                onSwitchToggled: newState => {
                                    root.hyprAnimEnabled = newState;
                                    root.setHyprKeyword("animations:enabled", newState ? 1 : 0);
                                }
                            }
                        }
                    }
                }

                // =============================================================
                // 1: DISPLAYS (Hyprland Monitors & Brightness)
                // =============================================================
                Loader {
                    Layout.fillWidth: true
                    active: root.activeCategory === 1
                    visible: active
                    sourceComponent: ColumnLayout {
                        spacing: Theme.spacing.md

                        SettingCard {
                            visible: root.brightnessAvailable
                            title: "Display Brightness"

                            SliderRow {
                                title: "Backlight Brightness"
                                fromValue: 2
                                toValue: 100
                                currentValue: Math.round(root.brightnessValue * 100)
                                unitSuffix: "%"
                                onValueChangedByUser: val => root.setBrightness(val / 100.0)
                            }
                        }

                        Repeater {
                            model: root.hyprMonitors

                            delegate: SettingCard {
                                id: monCard
                                required property var modelData
                                title: (modelData.name || "Display") + (modelData.description ? (" • " + modelData.description) : "")

                                InfoRow {
                                    label: "Resolution & Refresh"
                                    valueText: monCard.modelData.width + " × " + monCard.modelData.height
                                        + " @ " + Math.round(monCard.modelData.refreshRate) + " Hz"
                                }

                                InfoRow {
                                    label: "Position & VRR"
                                    valueText: monCard.modelData.x + ", " + monCard.modelData.y
                                        + " • VRR: " + (monCard.modelData.vrr ? "On" : "Off")
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Theme.spacing.xs

                                    Text {
                                        Layout.fillWidth: true
                                        text: "Scale"
                                        color: Theme.color.onSurfaceVariant
                                        font.family: Theme.typography.bodyMedium.family
                                        font.pixelSize: Theme.typography.bodyMedium.size
                                    }

                                    Repeater {
                                        model: [1.0, 1.25, 1.5, 2.0]

                                        delegate: ExpressiveButton {
                                            required property real modelData
                                            sizeSpec: "xs"
                                            text: modelData + "x"
                                            variant: Math.abs((monCard.modelData.scale || 1.0) - modelData) < 0.05 ? "filled" : "outlined"
                                            onClicked: root.setMonitorConfig(monCard.modelData, modelData, undefined)
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Theme.spacing.sm

                                    Text {
                                        Layout.fillWidth: true
                                        text: "Rotation"
                                        font.family: Theme.typography.bodyMedium.family
                                        font.pixelSize: Theme.typography.bodyMedium.size
                                        color: Theme.color.onSurfaceVariant
                                    }

                                    Repeater {
                                        model: [
                                            { label: "0°", val: 0 },
                                            { label: "90°", val: 1 },
                                            { label: "180°", val: 2 },
                                            { label: "270°", val: 3 }
                                        ]

                                        delegate: ExpressiveButton {
                                            required property var modelData
                                            sizeSpec: "xs"
                                            text: modelData.label
                                            variant: (monCard.modelData.transform || 0) === modelData.val ? "filled" : "outlined"
                                            onClicked: root.setMonitorConfig(monCard.modelData, undefined, modelData.val)
                                        }
                                    }
                                }
                            }
                        }

                        SettingCard {
                            visible: root.hyprMonitors.length === 0
                            title: "Connected Screens"

                            Repeater {
                                model: Quickshell.screens

                                delegate: InfoRow {
                                    required property ShellScreen modelData
                                    label: modelData.name || "Screen"
                                    valueText: modelData.width + " × " + modelData.height
                                }
                            }
                        }

                        SettingCard {
                            title: "Night Light (Blue Light Filter)"

                            ToggleRow {
                                title: "Enable Night Light"
                                subtitle: "Warm display color temperature using hyprsunset"
                                checkedValue: root.nightLightEnabled
                                onSwitchToggled: newState => {
                                    root.nightLightEnabled = newState;
                                    root.runAction(["sh", "-c", newState
                                        ? ("pkill -x hyprsunset; nohup hyprsunset -t " + root.nightLightTemp + " >/dev/null 2>&1 &")
                                        : "pkill -x hyprsunset"]);
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spacing.sm

                                Text {
                                    Layout.fillWidth: true
                                    text: "Color Temperature"
                                    font.family: Theme.typography.bodyMedium.family
                                    font.pixelSize: Theme.typography.bodyMedium.size
                                    color: Theme.color.onSurfaceVariant
                                }

                                Repeater {
                                    model: [
                                        { label: "3500K Warm", val: 3500 },
                                        { label: "4500K Balanced", val: 4500 },
                                        { label: "5500K Mild", val: 5500 }
                                    ]

                                    delegate: ExpressiveButton {
                                        required property var modelData
                                        sizeSpec: "xs"
                                        text: modelData.label
                                        variant: root.nightLightTemp === modelData.val ? "filled" : "outlined"
                                        onClicked: {
                                            root.nightLightTemp = modelData.val;
                                            if (root.nightLightEnabled)
                                                root.runAction(["sh", "-c", "pkill -x hyprsunset; nohup hyprsunset -t " + modelData.val + " >/dev/null 2>&1 &"]);
                                        }
                                    }
                                }
                            }
                        }

                        SettingCard {
                            title: "Adaptive Sync (VRR)"

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spacing.sm

                                Text {
                                    Layout.fillWidth: true
                                    text: "Variable Refresh Rate"
                                    font.family: Theme.typography.bodyMedium.family
                                    font.pixelSize: Theme.typography.bodyMedium.size
                                    color: Theme.color.onSurfaceVariant
                                }

                                Repeater {
                                    model: [
                                        { label: "Off", val: 0 },
                                        { label: "On", val: 1 },
                                        { label: "Fullscreen", val: 2 }
                                    ]

                                    delegate: ExpressiveButton {
                                        required property var modelData
                                        sizeSpec: "xs"
                                        text: modelData.label
                                        variant: root.hyprVrr === modelData.val ? "filled" : "outlined"
                                        onClicked: {
                                            root.hyprVrr = modelData.val;
                                            root.setHyprKeyword("misc:vrr", modelData.val);
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // =============================================================
                // 2: INPUT (Keyboard, Mouse & Touchpad via Hyprland)
                // =============================================================
                Loader {
                    Layout.fillWidth: true
                    active: root.activeCategory === 2
                    visible: active
                    sourceComponent: ColumnLayout {
                        spacing: Theme.spacing.md

                        SettingCard {
                            title: "Keyboard"

                            SliderRow {
                                title: "Key Repeat Rate"
                                subtitle: "Repeats per second when holding a key"
                                fromValue: 10
                                toValue: 80
                                currentValue: root.hyprRepeatRate
                                unitSuffix: " Hz"
                                onValueChangedByUser: val => {
                                    root.hyprRepeatRate = val;
                                    root.setHyprKeyword("input:repeat_rate", val);
                                }
                            }

                            SliderRow {
                                title: "Key Repeat Delay"
                                subtitle: "Delay before key repeat starts"
                                fromValue: 150
                                toValue: 1000
                                stepSize: 25
                                currentValue: root.hyprRepeatDelay
                                unitSuffix: " ms"
                                onValueChangedByUser: val => {
                                    root.hyprRepeatDelay = val;
                                    root.setHyprKeyword("input:repeat_delay", val);
                                }
                            }

                            ToggleRow {
                                title: "NumLock by Default"
                                subtitle: "Enable NumLock automatically at startup"
                                checkedValue: root.hyprNumlockDefault
                                onSwitchToggled: newState => {
                                    root.hyprNumlockDefault = newState;
                                    root.setHyprKeyword("input:numlock_by_default", newState ? 1 : 0);
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spacing.sm

                                Text {
                                    Layout.fillWidth: true
                                    text: "Keyboard Layout"
                                    font.family: Theme.typography.bodyMedium.family
                                    font.pixelSize: Theme.typography.bodyMedium.size
                                    color: Theme.color.onSurfaceVariant
                                }

                                Repeater {
                                    model: ["us", "br", "de", "es"]

                                    delegate: ExpressiveButton {
                                        required property string modelData
                                        sizeSpec: "xs"
                                        text: modelData.toUpperCase()
                                        variant: root.hyprKbLayout.split(",")[0].trim() === modelData ? "filled" : "outlined"
                                        onClicked: {
                                            root.hyprKbLayout = modelData;
                                            root.setHyprKeyword("input:kb_layout", modelData);
                                        }
                                    }
                                }
                            }

                            ToggleRow {
                                title: "Caps Lock as Escape"
                                subtitle: "Remap Caps Lock key to Escape (caps:escape)"
                                checkedValue: root.hyprKbOptions.split(",").map(s => s.trim()).indexOf("caps:escape") !== -1
                                onSwitchToggled: newState => {
                                    const parts = root.hyprKbOptions.split(",").map(s => s.trim()).filter(s => s !== "" && s !== "caps:escape");
                                    if (newState)
                                        parts.push("caps:escape");
                                    const nextOpt = parts.join(",");
                                    root.hyprKbOptions = nextOpt;
                                    root.setHyprKeyword("input:kb_options", nextOpt);
                                }
                            }
                        }

                        SettingCard {
                            title: "Mouse & Pointer"

                            SliderRow {
                                title: "Pointer Sensitivity"
                                subtitle: "Hyprland pointer speed (-1.0 to 1.0)"
                                fromValue: -1.0
                                toValue: 1.0
                                stepSize: 0.1
                                decimals: 1
                                currentValue: root.hyprSensitivity
                                onValueChangedByUser: val => {
                                    root.hyprSensitivity = val;
                                    root.setHyprKeyword("input:sensitivity", val);
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spacing.sm

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    Text {
                                        text: "Acceleration Profile"
                                        color: Theme.color.onSurface
                                        font.family: Theme.typography.bodyMedium.family
                                        font.pixelSize: Theme.typography.bodyMedium.size
                                        font.weight: Font.Medium
                                    }
                                    Text {
                                        text: "Flat disables pointer acceleration (raw input)"
                                        color: Theme.color.onSurfaceVariant
                                        font.family: Theme.typography.bodySmall.family
                                        font.pixelSize: Theme.typography.bodySmall.size
                                    }
                                }

                                ExpressiveButton {
                                    sizeSpec: "xs"
                                    text: "Adaptive"
                                    variant: root.hyprAccelProfile !== "flat" ? "filled" : "outlined"
                                    onClicked: {
                                        root.hyprAccelProfile = "adaptive";
                                        root.setHyprKeyword("input:accel_profile", "adaptive");
                                    }
                                }

                                ExpressiveButton {
                                    sizeSpec: "xs"
                                    text: "Flat"
                                    variant: root.hyprAccelProfile === "flat" ? "filled" : "outlined"
                                    onClicked: {
                                        root.hyprAccelProfile = "flat";
                                        root.setHyprKeyword("input:accel_profile", "flat");
                                    }
                                }
                            }

                            ToggleRow {
                                title: "Mouse Natural Scrolling"
                                subtitle: "Reverse mouse wheel scroll direction"
                                checkedValue: root.hyprNaturalScroll
                                onSwitchToggled: newState => {
                                    root.hyprNaturalScroll = newState;
                                    root.setHyprKeyword("input:natural_scroll", newState ? 1 : 0);
                                }
                            }
                        }

                        SettingCard {
                            title: "Touchpad"

                            ToggleRow {
                                title: "Tap to Click"
                                subtitle: "Single tap registers as left click"
                                checkedValue: root.hyprTouchpadTap
                                onSwitchToggled: newState => {
                                    root.hyprTouchpadTap = newState;
                                    root.setHyprKeyword("input:touchpad:tap-to-click", newState ? 1 : 0);
                                }
                            }

                            ToggleRow {
                                title: "Touchpad Natural Scrolling"
                                subtitle: "Two-finger scroll moves content naturally"
                                checkedValue: root.hyprTouchpadNaturalScroll
                                onSwitchToggled: newState => {
                                    root.hyprTouchpadNaturalScroll = newState;
                                    root.setHyprKeyword("input:touchpad:natural_scroll", newState ? 1 : 0);
                                }
                            }

                            ToggleRow {
                                title: "Disable While Typing"
                                subtitle: "Prevent accidental cursor jumps while typing on keyboard"
                                checkedValue: root.hyprTouchpadDisableWhileTyping
                                onSwitchToggled: newState => {
                                    root.hyprTouchpadDisableWhileTyping = newState;
                                    root.setHyprKeyword("input:touchpad:disable_while_typing", newState ? 1 : 0);
                                }
                            }
                        }
                    }
                }

                // =============================================================
                // 3: HYPRLAND & BINDS
                // =============================================================
                Loader {
                    Layout.fillWidth: true
                    active: root.activeCategory === 3
                    visible: active
                    sourceComponent: ColumnLayout {
                        spacing: Theme.spacing.md

                        SettingCard {
                            title: "Window Management"

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spacing.sm

                                Text {
                                    Layout.fillWidth: true
                                    text: "Tiling Layout"
                                    font.family: Theme.typography.bodyMedium.family
                                    font.pixelSize: Theme.typography.bodyMedium.size
                                    color: Theme.color.onSurfaceVariant
                                }

                                ExpressiveButton {
                                    sizeSpec: "xs"
                                    text: "Dwindle"
                                    variant: root.hyprLayout === "dwindle" ? "filled" : "outlined"
                                    onClicked: {
                                        root.hyprLayout = "dwindle";
                                        root.setHyprKeyword("general:layout", "dwindle");
                                    }
                                }

                                ExpressiveButton {
                                    sizeSpec: "xs"
                                    text: "Master"
                                    variant: root.hyprLayout === "master" ? "filled" : "outlined"
                                    onClicked: {
                                        root.hyprLayout = "master";
                                        root.setHyprKeyword("general:layout", "master");
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spacing.sm

                                Text {
                                    Layout.fillWidth: true
                                    text: "Window Focus"
                                    font.family: Theme.typography.bodyMedium.family
                                    font.pixelSize: Theme.typography.bodyMedium.size
                                    color: Theme.color.onSurfaceVariant
                                }

                                ExpressiveButton {
                                    sizeSpec: "xs"
                                    text: "Follow Mouse"
                                    variant: root.hyprFollowMouse === 1 ? "filled" : "outlined"
                                    onClicked: {
                                        root.hyprFollowMouse = 1;
                                        root.setHyprKeyword("input:follow_mouse", 1);
                                    }
                                }

                                ExpressiveButton {
                                    sizeSpec: "xs"
                                    text: "Click to Focus"
                                    variant: root.hyprFollowMouse === 0 ? "filled" : "outlined"
                                    onClicked: {
                                        root.hyprFollowMouse = 0;
                                        root.setHyprKeyword("input:follow_mouse", 0);
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spacing.sm

                                Text {
                                    Layout.fillWidth: true
                                    text: "Configuration"
                                    font.family: Theme.typography.bodyMedium.family
                                    font.pixelSize: Theme.typography.bodyMedium.size
                                    color: Theme.color.onSurfaceVariant
                                }

                                ExpressiveButton {
                                    sizeSpec: "xs"
                                    icon: "restart_alt"
                                    text: "Reload Hyprland Config"
                                    variant: "tonal"
                                    onClicked: root.runAction(["hyprctl", "reload"])
                                }
                            }
                        }

                        SettingCard {
                            title: "Multitasking & Focus Effects"

                            ToggleRow {
                                title: "Resize Windows from Border"
                                subtitle: "Drag window borders or corners with the mouse to resize"
                                checkedValue: root.hyprResizeOnBorder
                                onSwitchToggled: newState => {
                                    root.hyprResizeOnBorder = newState;
                                    root.setHyprKeyword("general:resize_on_border", newState ? 1 : 0);
                                }
                            }

                            ToggleRow {
                                title: "Dim Inactive Windows"
                                subtitle: "Subtly dim background windows to highlight the active one"
                                checkedValue: root.hyprDimInactive
                                onSwitchToggled: newState => {
                                    root.hyprDimInactive = newState;
                                    root.setHyprKeyword("decoration:dim_inactive", newState ? 1 : 0);
                                }
                            }

                            SliderRow {
                                title: "Inactive Dim Strength"
                                fromValue: 0.0
                                toValue: 0.6
                                stepSize: 0.05
                                decimals: 2
                                currentValue: root.hyprDimStrength
                                controlEnabled: root.hyprDimInactive
                                onValueChangedByUser: val => {
                                    root.hyprDimStrength = val;
                                    root.setHyprKeyword("decoration:dim_strength", Math.round(val * 100) / 100);
                                }
                            }
                        }

                        SettingCard {
                            title: "Active Keybindings"

                            ExpressiveSurface {
                                Layout.fillWidth: true
                                implicitHeight: 40
                                baseRadius: Theme.shape.medium
                                surfaceColor: Theme.color.surfaceContainerHigh
                                outlineColor: bindSearchInput.activeFocus ? Theme.color.primary : Theme.withAlpha(Theme.color.outlineVariant, 0.55)
                                outlineWidth: bindSearchInput.activeFocus ? 2 : 1

                                TextInput {
                                    id: bindSearchInput
                                    anchors.fill: parent
                                    anchors.leftMargin: Theme.spacing.md
                                    anchors.rightMargin: Theme.spacing.md
                                    verticalAlignment: TextInput.AlignVCenter
                                    color: Theme.color.onSurface
                                    selectionColor: Theme.color.primaryContainer
                                    selectedTextColor: Theme.color.onPrimaryContainer
                                    font.family: Theme.typography.bodyMedium.family
                                    font.pixelSize: Theme.typography.bodyMedium.size
                                    clip: true
                                    Component.onCompleted: text = root.bindSearchQuery
                                    onTextChanged: root.bindSearchQuery = text

                                    Text {
                                        anchors.fill: parent
                                        verticalAlignment: Text.AlignVCenter
                                        text: "Filter by key, dispatcher, or arg..."
                                        color: Theme.color.onSurfaceVariant
                                        font: bindSearchInput.font
                                        visible: !bindSearchInput.text && !bindSearchInput.activeFocus
                                        elide: Text.ElideRight
                                    }
                                }
                            }

                            Text {
                                visible: root.hyprBinds.length === 0
                                text: "No Hyprland keybindings detected (requires active Hyprland session)."
                                font.family: Theme.typography.bodyMedium.family
                                font.pixelSize: Theme.typography.bodyMedium.size
                                color: Theme.color.onSurfaceVariant
                                wrapMode: Text.WordWrap
                                Layout.fillWidth: true
                            }

                            Repeater {
                                model: {
                                    const q = root.bindSearchQuery.trim().toLowerCase();
                                    const list = root.hyprBinds || [];
                                    if (!q)
                                        return list.slice(0, 40);
                                    return list.filter(b => {
                                        const combo = root.formatKeyCombo(b.modmask, b.key).toLowerCase();
                                        const act = ((b.dispatcher || "") + " " + (b.arg || "")).toLowerCase();
                                        return combo.indexOf(q) !== -1 || act.indexOf(q) !== -1;
                                    }).slice(0, 40);
                                }

                                delegate: InfoRow {
                                    required property var modelData
                                    label: root.formatKeyCombo(modelData.modmask, modelData.key)
                                    valueText: (modelData.dispatcher || "") + (modelData.arg ? (" " + modelData.arg) : "")
                                }
                            }
                        }
                    }
                }

                // =============================================================
                // 4: NETWORK & WI-FI (Quickshell.Networking)
                // =============================================================
                Loader {
                    Layout.fillWidth: true
                    active: root.activeCategory === 4
                    visible: active
                    sourceComponent: ColumnLayout {
                        spacing: Theme.spacing.md

                        SettingCard {
                            title: "Network Overview"

                            InfoRow {
                                label: "Local IPv4 Address"
                                valueText: root.localIpAddress
                            }

                            InfoRow {
                                label: "Default Gateway"
                                valueText: root.netGateway
                            }

                            InfoRow {
                                label: "DNS Server"
                                valueText: root.netDns
                            }

                            ToggleRow {
                                title: "Wi-Fi"
                                subtitle: Networking.wifiHardwareEnabled
                                    ? (Networking.wifiEnabled ? "Wireless networking enabled" : "Wireless networking disabled")
                                    : "Hardware switch disabled"
                                controlEnabled: Networking.wifiHardwareEnabled
                                checkedValue: Networking.wifiEnabled
                                onSwitchToggled: newState => Networking.wifiEnabled = newState
                            }

                            ToggleRow {
                                visible: root.wifiDevice !== null
                                title: "Scan for Networks"
                                subtitle: root.wifiDevice && root.wifiDevice.scannerEnabled ? "Scanning nearby access points…" : "Enable active scanning"
                                checkedValue: root.wifiDevice ? root.wifiDevice.scannerEnabled : false
                                onSwitchToggled: newState => {
                                    if (root.wifiDevice)
                                        root.wifiDevice.scannerEnabled = newState;
                                }
                            }
                        }

                        SettingCard {
                            visible: root.wiredDevice !== null
                            title: "Wired Ethernet"

                            InfoRow {
                                label: "Link Status"
                                valueText: root.wiredDevice && root.wiredDevice.hasLink ? "Connected" : "No cable / Link down"
                            }

                            InfoRow {
                                visible: root.wiredDevice && root.wiredDevice.hasLink && root.wiredDevice.linkSpeed > 0
                                label: "Link Speed"
                                valueText: root.wiredDevice ? (root.wiredDevice.linkSpeed + " Mbps") : ""
                            }
                        }

                        SettingCard {
                            visible: root.pendingWifiNetwork !== null
                            title: root.pendingWifiNetwork ? ("Connect to " + root.pendingWifiNetwork.name) : "Connect"

                            ExpressiveSurface {
                                Layout.fillWidth: true
                                implicitHeight: 40
                                baseRadius: Theme.shape.medium
                                surfaceColor: Theme.color.surfaceContainerHigh
                                outlineColor: wifiPwInput.activeFocus ? Theme.color.primary : Theme.withAlpha(Theme.color.outlineVariant, 0.55)
                                outlineWidth: wifiPwInput.activeFocus ? 2 : 1

                                TextInput {
                                    id: wifiPwInput
                                    anchors.fill: parent
                                    anchors.leftMargin: Theme.spacing.md
                                    anchors.rightMargin: Theme.spacing.md
                                    verticalAlignment: TextInput.AlignVCenter
                                    echoMode: TextInput.Password
                                    color: Theme.color.onSurface
                                    font.family: Theme.typography.bodyMedium.family
                                    font.pixelSize: Theme.typography.bodyMedium.size
                                    onTextChanged: root.wifiPasswordInput = text
                                    clip: true

                                    Connections {
                                        target: root
                                        function onWifiPasswordInputChanged() {
                                            if (wifiPwInput.text !== root.wifiPasswordInput)
                                                wifiPwInput.text = root.wifiPasswordInput;
                                        }
                                    }

                                    Text {
                                        anchors.fill: parent
                                        verticalAlignment: Text.AlignVCenter
                                        visible: !wifiPwInput.text && !wifiPwInput.activeFocus
                                        text: "Enter Wi-Fi passphrase"
                                        color: Theme.color.onSurfaceVariant
                                        font: wifiPwInput.font
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spacing.sm

                                Item { Layout.fillWidth: true }

                                ExpressiveButton {
                                    sizeSpec: "xs"
                                    variant: "outlined"
                                    text: "Cancel"
                                    onClicked: {
                                        root.pendingWifiNetwork = null;
                                        root.wifiPasswordInput = "";
                                    }
                                }

                                ExpressiveButton {
                                    sizeSpec: "xs"
                                    variant: "filled"
                                    text: "Join"
                                    onClicked: {
                                        if (!root.pendingWifiNetwork)
                                            return;
                                        nmConnectProc.command = [
                                            "nmcli", "dev", "wifi", "connect",
                                            root.pendingWifiNetwork.name,
                                            "password", root.wifiPasswordInput
                                        ];
                                        nmConnectProc.running = true;
                                    }
                                }
                            }
                        }

                        SettingCard {
                            title: "Available Networks"

                            Text {
                                visible: !root.wifiDevice || !Networking.wifiEnabled
                                text: !root.wifiDevice ? "No Wi-Fi adapter detected." : "Turn on Wi-Fi to view available networks."
                                color: Theme.color.onSurfaceVariant
                                font.family: Theme.typography.bodyMedium.family
                                font.pixelSize: Theme.typography.bodyMedium.size
                            }

                            Repeater {
                                model: (root.wifiDevice && Networking.wifiEnabled) ? root.wifiDevice.networks : null

                                delegate: ExpressiveSurface {
                                    id: netItem
                                    required property var modelData

                                    Layout.fillWidth: true
                                    implicitHeight: 48
                                    baseRadius: Theme.shape.medium
                                    surfaceColor: modelData.connected ? Theme.color.secondaryContainer : Theme.color.surfaceContainerHigh

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: Theme.spacing.md
                                        anchors.rightMargin: Theme.spacing.sm
                                        spacing: Theme.spacing.sm

                                        MaterialSymbol {
                                            Layout.alignment: Qt.AlignVCenter
                                            icon: "wifi"
                                            iconSize: 18
                                            fill: netItem.modelData.connected ? 1.0 : 0.0
                                            color: netItem.modelData.connected ? Theme.color.onSecondaryContainer : Theme.color.primary
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            Layout.alignment: Qt.AlignVCenter
                                            spacing: 1

                                            Text {
                                                Layout.fillWidth: true
                                                elide: Text.ElideRight
                                                text: netItem.modelData.name || "Hidden Network"
                                                color: netItem.modelData.connected ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                                                font.family: Theme.typography.bodyMedium.family
                                                font.pixelSize: Theme.typography.bodyMedium.size
                                                font.weight: netItem.modelData.connected ? Font.Bold : Font.Medium
                                            }

                                            Text {
                                                text: (netItem.modelData.connected ? "Connected • " : (netItem.modelData.known ? "Saved • " : ""))
                                                    + Math.round(netItem.modelData.signalStrength * 100) + "%"
                                                color: netItem.modelData.connected
                                                    ? Theme.withAlpha(Theme.color.onSecondaryContainer, 0.8)
                                                    : Theme.color.onSurfaceVariant
                                                font.family: Theme.typography.labelSmall.family
                                                font.pixelSize: Theme.typography.labelSmall.size
                                            }
                                        }

                                        ExpressiveButton {
                                            visible: netItem.modelData.known && !netItem.modelData.connected
                                            sizeSpec: "xs"
                                            variant: "text"
                                            text: "Forget"
                                            onClicked: netItem.modelData.forget()
                                        }

                                        ExpressiveButton {
                                            sizeSpec: "xs"
                                            variant: netItem.modelData.connected ? "outlined" : "tonal"
                                            text: netItem.modelData.connected ? "Disconnect" : "Connect"
                                            onClicked: {
                                                if (netItem.modelData.connected) {
                                                    netItem.modelData.disconnect();
                                                } else if (netItem.modelData.known || netItem.modelData.security === WifiSecurityType.Open) {
                                                    netItem.modelData.connect();
                                                } else {
                                                    root.pendingWifiNetwork = netItem.modelData;
                                                    root.wifiPasswordInput = "";
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // =============================================================
                // 5: BLUETOOTH (Quickshell.Bluetooth)
                // =============================================================
                Loader {
                    Layout.fillWidth: true
                    active: root.activeCategory === 5
                    visible: active
                    sourceComponent: ColumnLayout {
                        spacing: Theme.spacing.md

                        SettingCard {
                            title: "Bluetooth Adapter"

                            Text {
                                visible: !root.btAdapter
                                text: "No Bluetooth adapter detected."
                                color: Theme.color.onSurfaceVariant
                                font.family: Theme.typography.bodyMedium.family
                                font.pixelSize: Theme.typography.bodyMedium.size
                            }

                            ToggleRow {
                                visible: root.btAdapter !== null
                                title: "Bluetooth"
                                subtitle: root.btAdapter ? ("Adapter: " + (root.btAdapter.name || root.btAdapter.adapterId)) : ""
                                checkedValue: root.btAdapter ? root.btAdapter.enabled : false
                                onSwitchToggled: newState => {
                                    if (root.btAdapter)
                                        root.btAdapter.enabled = newState;
                                }
                            }

                            ToggleRow {
                                visible: root.btAdapter !== null && root.btAdapter.enabled
                                title: "Scan for Devices"
                                subtitle: root.btAdapter && root.btAdapter.discovering ? "Discovering nearby devices…" : "Search for new Bluetooth devices"
                                checkedValue: root.btAdapter ? root.btAdapter.discovering : false
                                onSwitchToggled: newState => {
                                    if (root.btAdapter)
                                        root.btAdapter.discovering = newState;
                                }
                            }

                            ToggleRow {
                                visible: root.btAdapter !== null && root.btAdapter.enabled
                                title: "Discoverable"
                                subtitle: "Allow nearby devices to find this computer"
                                checkedValue: root.btAdapter ? root.btAdapter.discoverable : false
                                onSwitchToggled: newState => {
                                    if (root.btAdapter)
                                        root.btAdapter.discoverable = newState;
                                }
                            }
                        }

                        SettingCard {
                            visible: root.btAdapter !== null && root.btAdapter.enabled
                            title: "Devices"

                            Repeater {
                                model: (root.btAdapter && root.btAdapter.enabled) ? Bluetooth.devices : null

                                delegate: ExpressiveSurface {
                                    id: btItem
                                    required property BluetoothDevice modelData

                                    Layout.fillWidth: true
                                    implicitHeight: 52
                                    baseRadius: Theme.shape.medium
                                    surfaceColor: modelData.connected ? Theme.color.secondaryContainer : Theme.color.surfaceContainerHigh

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: Theme.spacing.md
                                        anchors.rightMargin: Theme.spacing.sm
                                        spacing: Theme.spacing.sm

                                        MaterialSymbol {
                                            Layout.alignment: Qt.AlignVCenter
                                            icon: btItem.modelData.connected ? "bluetooth_connected" : "bluetooth"
                                            iconSize: 18
                                            fill: btItem.modelData.connected ? 1.0 : 0.0
                                            color: btItem.modelData.connected ? Theme.color.onSecondaryContainer : Theme.color.primary
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            Layout.alignment: Qt.AlignVCenter
                                            spacing: 1

                                            Text {
                                                Layout.fillWidth: true
                                                elide: Text.ElideRight
                                                text: btItem.modelData.name || btItem.modelData.deviceName || btItem.modelData.address
                                                color: btItem.modelData.connected ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                                                font.family: Theme.typography.bodyMedium.family
                                                font.pixelSize: Theme.typography.bodyMedium.size
                                                font.weight: btItem.modelData.connected ? Font.Bold : Font.Medium
                                            }

                                            Text {
                                                text: {
                                                    let parts = [];
                                                    if (btItem.modelData.connected) parts.push("Connected");
                                                    else if (btItem.modelData.paired) parts.push("Paired");
                                                    else parts.push(btItem.modelData.address);
                                                    if (btItem.modelData.batteryAvailable)
                                                        parts.push(Math.round(btItem.modelData.battery * 100) + "% battery");
                                                    return parts.join(" • ");
                                                }
                                                color: btItem.modelData.connected
                                                    ? Theme.withAlpha(Theme.color.onSecondaryContainer, 0.8)
                                                    : Theme.color.onSurfaceVariant
                                                font.family: Theme.typography.labelSmall.family
                                                font.pixelSize: Theme.typography.labelSmall.size
                                            }
                                        }

                                        ExpressiveButton {
                                            visible: btItem.modelData.paired && !btItem.modelData.connected
                                            sizeSpec: "xs"
                                            variant: "text"
                                            text: "Forget"
                                            onClicked: btItem.modelData.forget()
                                        }

                                        ExpressiveButton {
                                            sizeSpec: "xs"
                                            variant: btItem.modelData.connected ? "outlined" : "tonal"
                                            text: btItem.modelData.connected ? "Disconnect" : (btItem.modelData.paired ? "Connect" : "Pair")
                                            onClicked: {
                                                if (btItem.modelData.connected)
                                                    btItem.modelData.disconnect();
                                                else if (btItem.modelData.paired)
                                                    btItem.modelData.connect();
                                                else
                                                    btItem.modelData.pair();
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // =============================================================
                // 6: SOUND & MEDIA (PipeWire Devices, App Streams & MPRIS)
                // =============================================================
                Loader {
                    Layout.fillWidth: true
                    active: root.activeCategory === 6
                    visible: active
                    sourceComponent: ColumnLayout {
                        spacing: Theme.spacing.md

                        SettingCard {
                            title: "Audio Output"

                            ToggleRow {
                                title: "Mute Output"
                                subtitle: root.defaultSink ? (root.defaultSink.description || root.defaultSink.name) : "No output device"
                                controlEnabled: root.defaultSink && root.defaultSink.audio
                                checkedValue: (root.defaultSink && root.defaultSink.audio) ? root.defaultSink.audio.muted : false
                                onSwitchToggled: newState => {
                                    if (root.defaultSink && root.defaultSink.audio)
                                        root.defaultSink.audio.muted = newState;
                                }
                            }

                            SliderRow {
                                title: "Output Volume"
                                fromValue: 0
                                toValue: 100
                                controlEnabled: root.defaultSink && root.defaultSink.audio
                                currentValue: (root.defaultSink && root.defaultSink.audio) ? Math.round(root.defaultSink.audio.volume * 100) : 0
                                unitSuffix: "%"
                                onValueChangedByUser: val => {
                                    if (root.defaultSink && root.defaultSink.audio) {
                                        if (root.defaultSink.audio.muted && val > 0)
                                            root.defaultSink.audio.muted = false;
                                        root.defaultSink.audio.volume = val / 100.0;
                                    }
                                }
                            }

                            Repeater {
                                model: Pipewire.nodes

                                delegate: ExpressiveSurface {
                                    id: sinkNode
                                    required property PwNode modelData

                                    readonly property bool isOutputSink: modelData && modelData.isSink && !modelData.isStream && modelData.audio !== null
                                    readonly property bool isDefault: root.defaultSink === modelData

                                    visible: isOutputSink
                                    Layout.fillWidth: true
                                    implicitHeight: isOutputSink ? 42 : 0
                                    interactive: true
                                    active: isDefault
                                    baseRadius: Theme.shape.medium
                                    activeRadius: Theme.shape.medium
                                    surfaceColor: isDefault ? Theme.color.secondaryContainer : Theme.color.surfaceContainerHigh
                                    stateColor: isDefault ? Theme.color.onSecondaryContainer : Theme.color.onSurface

                                    onClicked: Pipewire.preferredDefaultAudioSink = sinkNode.modelData

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: Theme.spacing.md
                                        anchors.rightMargin: Theme.spacing.md
                                        spacing: Theme.spacing.sm

                                        MaterialSymbol {
                                            Layout.alignment: Qt.AlignVCenter
                                            icon: "volume_up"
                                            iconSize: 17
                                            fill: sinkNode.isDefault ? 1.0 : 0.0
                                            color: sinkNode.isDefault ? Theme.color.onSecondaryContainer : Theme.color.onSurfaceVariant
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            text: sinkNode.modelData ? (sinkNode.modelData.description || sinkNode.modelData.name) : ""
                                            color: sinkNode.isDefault ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                                            font.family: Theme.typography.bodyMedium.family
                                            font.pixelSize: Theme.typography.bodyMedium.size
                                            font.weight: sinkNode.isDefault ? Font.Bold : Font.Medium
                                        }

                                        MaterialSymbol {
                                            Layout.alignment: Qt.AlignVCenter
                                            visible: sinkNode.isDefault
                                            icon: "check"
                                            iconSize: 16
                                            color: Theme.color.onSecondaryContainer
                                        }
                                    }
                                }
                            }
                        }

                        SettingCard {
                            title: "Audio Input (Microphone)"

                            ToggleRow {
                                title: "Mute Microphone"
                                subtitle: root.defaultSource ? (root.defaultSource.description || root.defaultSource.name) : "No input device"
                                controlEnabled: root.defaultSource && root.defaultSource.audio
                                checkedValue: (root.defaultSource && root.defaultSource.audio) ? root.defaultSource.audio.muted : false
                                onSwitchToggled: newState => {
                                    if (root.defaultSource && root.defaultSource.audio)
                                        root.defaultSource.audio.muted = newState;
                                }
                            }

                            SliderRow {
                                title: "Input Volume"
                                fromValue: 0
                                toValue: 100
                                controlEnabled: root.defaultSource && root.defaultSource.audio
                                currentValue: (root.defaultSource && root.defaultSource.audio) ? Math.round(root.defaultSource.audio.volume * 100) : 0
                                unitSuffix: "%"
                                onValueChangedByUser: val => {
                                    if (root.defaultSource && root.defaultSource.audio) {
                                        if (root.defaultSource.audio.muted && val > 0)
                                            root.defaultSource.audio.muted = false;
                                        root.defaultSource.audio.volume = val / 100.0;
                                    }
                                }
                            }

                            Repeater {
                                model: Pipewire.nodes

                                delegate: ExpressiveSurface {
                                    id: srcNode
                                    required property PwNode modelData

                                    readonly property bool isInputSrc: modelData && !modelData.isSink && !modelData.isStream && modelData.audio !== null
                                    readonly property bool isDefault: root.defaultSource === modelData

                                    visible: isInputSrc
                                    Layout.fillWidth: true
                                    implicitHeight: isInputSrc ? 42 : 0
                                    interactive: true
                                    active: isDefault
                                    baseRadius: Theme.shape.medium
                                    activeRadius: Theme.shape.medium
                                    surfaceColor: isDefault ? Theme.color.secondaryContainer : Theme.color.surfaceContainerHigh
                                    stateColor: isDefault ? Theme.color.onSecondaryContainer : Theme.color.onSurface

                                    onClicked: Pipewire.preferredDefaultAudioSource = srcNode.modelData

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: Theme.spacing.md
                                        anchors.rightMargin: Theme.spacing.md
                                        spacing: Theme.spacing.sm

                                        MaterialSymbol {
                                            Layout.alignment: Qt.AlignVCenter
                                            icon: "mic"
                                            iconSize: 17
                                            fill: srcNode.isDefault ? 1.0 : 0.0
                                            color: srcNode.isDefault ? Theme.color.onSecondaryContainer : Theme.color.onSurfaceVariant
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            text: srcNode.modelData ? (srcNode.modelData.description || srcNode.modelData.name) : ""
                                            color: srcNode.isDefault ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                                            font.family: Theme.typography.bodyMedium.family
                                            font.pixelSize: Theme.typography.bodyMedium.size
                                            font.weight: srcNode.isDefault ? Font.Bold : Font.Medium
                                        }

                                        MaterialSymbol {
                                            Layout.alignment: Qt.AlignVCenter
                                            visible: srcNode.isDefault
                                            icon: "check"
                                            iconSize: 16
                                            color: Theme.color.onSecondaryContainer
                                        }
                                    }
                                }
                            }
                        }

                        SettingCard {
                            title: "Application Volume Mixer"

                            Repeater {
                                model: Pipewire.nodes

                                delegate: ColumnLayout {
                                    id: streamItem
                                    required property PwNode modelData

                                    readonly property bool isAppStream: modelData && modelData.isStream && modelData.audio !== null

                                    visible: isAppStream
                                    Layout.fillWidth: true
                                    spacing: Theme.spacing.xs

                                    PwObjectTracker {
                                        objects: streamItem.isAppStream ? [streamItem.modelData] : []
                                    }

                                    SliderRow {
                                        title: streamItem.modelData ? (streamItem.modelData.description || streamItem.modelData.name || "App Stream") : ""
                                        fromValue: 0
                                        toValue: 100
                                        currentValue: (streamItem.modelData && streamItem.modelData.audio) ? Math.round(streamItem.modelData.audio.volume * 100) : 0
                                        unitSuffix: "%"
                                        onValueChangedByUser: val => {
                                            if (streamItem.modelData && streamItem.modelData.audio)
                                                streamItem.modelData.audio.volume = val / 100.0;
                                        }
                                    }
                                }
                            }
                        }

                        SettingCard {
                            visible: Mpris.players.values.length > 0
                            title: "Active Media Players"

                            Repeater {
                                model: Mpris.players

                                delegate: ExpressiveSurface {
                                    id: playerRow
                                    required property MprisPlayer modelData

                                    Layout.fillWidth: true
                                    implicitHeight: 48
                                    baseRadius: Theme.shape.medium
                                    surfaceColor: Theme.color.surfaceContainerHigh

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: Theme.spacing.md
                                        anchors.rightMargin: Theme.spacing.sm
                                        spacing: Theme.spacing.sm

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            Layout.alignment: Qt.AlignVCenter
                                            spacing: 1

                                            Text {
                                                Layout.fillWidth: true
                                                elide: Text.ElideRight
                                                text: playerRow.modelData.trackTitle || playerRow.modelData.identity || "Media"
                                                color: Theme.color.onSurface
                                                font.family: Theme.typography.bodyMedium.family
                                                font.pixelSize: Theme.typography.bodyMedium.size
                                                font.weight: Font.Medium
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                elide: Text.ElideRight
                                                text: playerRow.modelData.trackArtist || playerRow.modelData.identity || ""
                                                color: Theme.color.onSurfaceVariant
                                                font.family: Theme.typography.labelSmall.family
                                                font.pixelSize: Theme.typography.labelSmall.size
                                            }
                                        }

                                        ExpressiveIconButton {
                                            Layout.alignment: Qt.AlignVCenter
                                            size: 32
                                            iconSize: 18
                                            icon: playerRow.modelData.isPlaying ? "pause" : "play_arrow"
                                            variant: "tonal"
                                            onClicked: playerRow.modelData.togglePlaying()
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // =============================================================
                // 7: NOTIFICATIONS
                // =============================================================
                Loader {
                    Layout.fillWidth: true
                    active: root.activeCategory === 7
                    visible: active
                    sourceComponent: ColumnLayout {
                        spacing: Theme.spacing.md

                        SettingCard {
                            title: "Notifications & Popups"

                            ToggleRow {
                                title: "Do Not Disturb"
                                subtitle: "Silence desktop notification popups while keeping history"
                                settingKey: "dndEnabled"
                                checkedValue: ConfigService.dndEnabled
                            }

                            ToggleRow {
                                title: "Allow Critical in DND"
                                subtitle: "Always show urgent/critical notifications even when DND is on"
                                settingKey: "criticalBypassDnd"
                                checkedValue: ConfigService.criticalBypassDnd
                            }

                            SliderRow {
                                title: "Max Simultaneous Popups"
                                settingKey: "maxNotificationPopups"
                                fromValue: 1
                                toValue: 8
                                stepSize: 1
                                currentValue: ConfigService.maxNotificationPopups
                            }

                            SliderRow {
                                title: "Popup Auto-Expire Timeout"
                                subtitle: "How long toast popups remain visible before expiring"
                                settingKey: "notificationTimeoutMs"
                                fromValue: 1500
                                toValue: 15000
                                stepSize: 500
                                unitSuffix: " ms"
                                currentValue: ConfigService.notificationTimeoutMs
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spacing.sm

                                Text {
                                    Layout.fillWidth: true
                                    text: "Test Delivery"
                                    font.family: Theme.typography.bodyMedium.family
                                    font.pixelSize: Theme.typography.bodyMedium.size
                                    color: Theme.color.onSurfaceVariant
                                }

                                ExpressiveButton {
                                    sizeSpec: "xs"
                                    icon: "notifications"
                                    text: "Normal Test"
                                    variant: "tonal"
                                    onClicked: root.runAction(["notify-send", "Quickshell Settings", "Notification popups are working."])
                                }

                                ExpressiveButton {
                                    sizeSpec: "xs"
                                    icon: "notifications"
                                    text: "Critical Test"
                                    variant: "outlined"
                                    onClicked: root.runAction(["notify-send", "-u", "critical", "Critical Alert", "Critical notifications bypass DND when enabled."])
                                }
                            }
                        }
                    }
                }

                // =============================================================
                // 8: POWER & BATTERY
                // =============================================================
                Loader {
                    Layout.fillWidth: true
                    active: root.activeCategory === 8
                    visible: active
                    sourceComponent: ColumnLayout {
                        spacing: Theme.spacing.md

                        SettingCard {
                            title: "Power Profile"

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spacing.sm

                                ExpressiveButton {
                                    Layout.fillWidth: true
                                    sizeSpec: "s"
                                    icon: "energy_savings_leaf"
                                    text: "Power Saver"
                                    variant: PowerProfiles.profile === PowerProfile.PowerSaver ? "filled" : "outlined"
                                    onClicked: PowerProfiles.profile = PowerProfile.PowerSaver
                                }

                                ExpressiveButton {
                                    Layout.fillWidth: true
                                    sizeSpec: "s"
                                    icon: "balance"
                                    text: "Balanced"
                                    variant: PowerProfiles.profile === PowerProfile.Balanced ? "filled" : "outlined"
                                    onClicked: PowerProfiles.profile = PowerProfile.Balanced
                                }

                                ExpressiveButton {
                                    visible: PowerProfiles.hasPerformanceProfile
                                    Layout.fillWidth: true
                                    sizeSpec: "s"
                                    icon: "bolt"
                                    text: "Performance"
                                    variant: PowerProfiles.profile === PowerProfile.Performance ? "filled" : "outlined"
                                    onClicked: PowerProfiles.profile = PowerProfile.Performance
                                }
                            }
                        }

                        SettingCard {
                            title: "Battery & Supply"

                            InfoRow {
                                label: "Power Source"
                                valueText: (UPower.displayDevice && UPower.displayDevice.isLaptopBattery && UPower.displayDevice.isPresent)
                                    ? ((UPower.displayDevice.state === UPowerDeviceState.Charging || UPower.displayDevice.state === UPowerDeviceState.FullyCharged) ? "AC / Charging" : "Battery")
                                    : "AC Power"
                            }

                            InfoRow {
                                visible: UPower.displayDevice && UPower.displayDevice.isLaptopBattery && UPower.displayDevice.isPresent
                                label: "Charge Level"
                                valueText: UPower.displayDevice ? Math.round((UPower.displayDevice.percentage <= 1.0 ? UPower.displayDevice.percentage * 100 : UPower.displayDevice.percentage)) + "%" : ""
                            }
                        }

                        SettingCard {
                            title: "Idle & Screen Lock"

                            ToggleRow {
                                title: "Idle Daemon (hypridle)"
                                subtitle: root.hypridleRunning ? "Active — automatic screen lock/DPMS enabled" : "Stopped — screen will not auto-lock"
                                checkedValue: root.hypridleRunning
                                onSwitchToggled: newState => {
                                    root.hypridleRunning = newState;
                                    root.runAction(["sh", "-c", newState ? "nohup hypridle >/dev/null 2>&1 &" : "pkill -x hypridle"]);
                                }
                            }

                            ToggleRow {
                                title: "Keep Awake (Inhibit Sleep)"
                                subtitle: root.caffeineEnabled ? "Preventing idle & automatic sleep" : "Normal power-saving sleep behavior"
                                checkedValue: root.caffeineEnabled
                                onSwitchToggled: newState => {
                                    root.caffeineEnabled = newState;
                                    root.runAction(["sh", "-c", newState
                                        ? "pkill -f '^systemd-inhibit .*quickshell-awake'; nohup systemd-inhibit --what=idle:sleep --who=quickshell-awake --why='User requested Keep Awake' sleep infinity >/dev/null 2>&1 &"
                                        : "pkill -f '^systemd-inhibit .*quickshell-awake'"]);
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spacing.sm

                                Text {
                                    Layout.fillWidth: true
                                    text: "Lock Session"
                                    font.family: Theme.typography.bodyMedium.family
                                    font.pixelSize: Theme.typography.bodyMedium.size
                                    color: Theme.color.onSurfaceVariant
                                }

                                ExpressiveButton {
                                    sizeSpec: "xs"
                                    text: "Lock Screen Now"
                                    variant: "tonal"
                                    onClicked: root.runAction(["sh", "-c", "command -v hyprlock >/dev/null 2>&1 && hyprlock || loginctl lock-session"])
                                }
                            }
                        }

                        SettingCard {
                            id: powerActionsCard
                            title: "Session & Power Actions"

                            property string pendingPowerAction: ""

                            Timer {
                                id: powerConfirmTimer
                                interval: 4000
                                repeat: false
                                onTriggered: powerActionsCard.pendingPowerAction = ""
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spacing.sm

                                Repeater {
                                    model: [
                                        { id: "suspend", label: "Suspend", icon: "bedtime", cmd: ["systemctl", "suspend"], variant: "tonal" },
                                        { id: "reboot", label: "Reboot", icon: "restart_alt", cmd: ["systemctl", "reboot"], variant: "tonal" },
                                        { id: "poweroff", label: "Power Off", icon: "power_settings_new", cmd: ["systemctl", "poweroff"], variant: "outlined" }
                                    ]

                                    delegate: ExpressiveButton {
                                        required property var modelData
                                        readonly property bool isPending: powerActionsCard.pendingPowerAction === modelData.id

                                        Layout.fillWidth: true
                                        sizeSpec: "s"
                                        variant: isPending ? "filled" : modelData.variant
                                        icon: isPending ? "check" : modelData.icon
                                        text: isPending ? ("Confirm " + modelData.label + "?") : modelData.label
                                        onClicked: {
                                            if (!isPending) {
                                                powerActionsCard.pendingPowerAction = modelData.id;
                                                powerConfirmTimer.restart();
                                                return;
                                            }
                                            powerActionsCard.pendingPowerAction = "";
                                            powerConfirmTimer.stop();
                                            root.runAction(modelData.cmd);
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // =============================================================
                // 9: SYSTEM & TIME
                // =============================================================
                Loader {
                    Layout.fillWidth: true
                    active: root.activeCategory === 9
                    visible: active
                    sourceComponent: ColumnLayout {
                        spacing: Theme.spacing.md

                        SettingCard {
                            title: "Date & Time"

                            ToggleRow {
                                title: "Automatic Network Time (NTP)"
                                subtitle: "Synchronize system clock automatically"
                                checkedValue: root.ntpEnabled
                                onSwitchToggled: newState => {
                                    root.ntpEnabled = newState;
                                    root.runAction(["timedatectl", "set-ntp", newState ? "true" : "false"]);
                                }
                            }

                            InfoRow {
                                label: "Timezone"
                                valueText: root.systemTimezone
                            }

                            InfoRow {
                                label: "System Locale"
                                valueText: root.sysLocale
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spacing.xs

                                Text {
                                    Layout.fillWidth: true
                                    text: "Quick Timezone"
                                    font.family: Theme.typography.bodyMedium.family
                                    font.pixelSize: Theme.typography.bodyMedium.size
                                    color: Theme.color.onSurfaceVariant
                                }

                                Repeater {
                                    model: ["UTC", "America/Sao_Paulo", "America/New_York", "Europe/London"]

                                    delegate: ExpressiveButton {
                                        required property string modelData
                                        sizeSpec: "xs"
                                        text: modelData.split("/").pop().replace("_", " ")
                                        variant: root.systemTimezone === modelData ? "filled" : "outlined"
                                        onClicked: {
                                            root.systemTimezone = modelData;
                                            root.runAction(["timedatectl", "set-timezone", modelData]);
                                        }
                                    }
                                }
                            }
                        }

                        SettingCard {
                            title: "Storage & Disk Usage"

                            InfoRow {
                                label: "Root (/)"
                                valueText: root.sysDiskRoot
                            }

                            InfoRow {
                                label: "Home (/home)"
                                valueText: root.sysDiskHome
                            }
                        }

                        SettingCard {
                            title: "Default Applications"

                            InfoRow {
                                label: "Web Browser"
                                valueText: root.defaultBrowser
                            }

                            InfoRow {
                                label: "File Manager"
                                valueText: root.defaultFileManager
                            }
                        }

                        SettingCard {
                            title: "About This System"

                            InfoRow {
                                label: "Operating System"
                                valueText: root.sysOsName
                            }

                            InfoRow {
                                label: "Hostname"
                                valueText: root.sysHostname
                            }

                            InfoRow {
                                label: "Kernel"
                                valueText: root.sysKernel
                            }

                            InfoRow {
                                label: "Processor"
                                valueText: root.sysCpu
                            }

                            InfoRow {
                                label: "Graphics (GPU)"
                                valueText: root.sysGpu
                            }

                            InfoRow {
                                label: "Memory Usage"
                                valueText: root.sysMemory
                            }

                            InfoRow {
                                label: "Uptime"
                                valueText: root.sysUptime
                            }

                            InfoRow {
                                label: "User"
                                valueText: Quickshell.env("USER") || "unknown"
                            }

                            InfoRow {
                                label: "Desktop Session"
                                valueText: Quickshell.env("XDG_CURRENT_DESKTOP") || Quickshell.env("XDG_SESSION_DESKTOP") || "Wayland"
                            }

                            InfoRow {
                                label: "Config File"
                                valueText: ConfigService.configPath
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spacing.sm

                                ExpressiveButton {
                                    Layout.fillWidth: true
                                    sizeSpec: "s"
                                    variant: "tonal"
                                    icon: "restart_alt"
                                    text: "Refresh System Info"
                                    onClicked: root.refreshSystemInfo()
                                }

                                ExpressiveButton {
                                    Layout.fillWidth: true
                                    sizeSpec: "s"
                                    variant: "outlined"
                                    text: "Open Config Folder"
                                    onClicked: root.runAction(["xdg-open", Quickshell.env("HOME") + "/.config/quickshell"])
                                }
                            }
                        }
                    }
                }
            }
            }
        }
    }
}
