pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Keep Awake (managed systemd-inhibit child process — cleanly terminates on toggle or shell exit)
    property bool keepAwakeEnabled: false

    // Night Light (hyprsunset daemon)
    property bool nightLightEnabled: false
    property int nightLightTemp: 4500

    readonly property var powerActions: [
        { id: "lock",     label: "Lock",     icon: "lock",               danger: false },
        { id: "suspend",  label: "Suspend",  icon: "bedtime",            danger: false },
        { id: "logout",   label: "Log Out",  icon: "logout",             danger: false },
        { id: "reboot",   label: "Restart",  icon: "restart_alt",        danger: false },
        { id: "shutdown", label: "Shutdown", icon: "power_settings_new", danger: true  }
    ]

    function toggleKeepAwake() {
        root.keepAwakeEnabled = !root.keepAwakeEnabled;
    }

    function refreshNightLight() {
        if (!nightLightCheckProc.running)
            nightLightCheckProc.running = true;
    }

    function toggleNightLight(tempOverride) {
        if (nightLightToggleProc.running)
            return;
        const temp = (typeof tempOverride === "number" && Number.isFinite(tempOverride) && tempOverride >= 1000)
            ? Math.round(tempOverride)
            : root.nightLightTemp;
        root.nightLightTemp = temp;
        const enable = !root.nightLightEnabled;
        if (enable) {
            nightLightToggleProc.command = [
                "sh", "-c",
                "pkill -x hyprsunset 2>/dev/null || true; "
                + "for i in 1 2 3 4 5 6 7 8 9 10; do pgrep -x hyprsunset >/dev/null || break; sleep 0.05; done; "
                + "command -v hyprsunset >/dev/null 2>&1 || exit 127; "
                + "nohup hyprsunset -t \"$1\" </dev/null >/dev/null 2>&1 &",
                "_",
                String(temp)
            ];
        } else {
            nightLightToggleProc.command = ["sh", "-c", "pkill -x hyprsunset 2>/dev/null || true"];
        }
        nightLightToggleProc.running = true;
    }

    function executePowerAction(actionId) {
        switch (actionId) {
        case "lock":
            Quickshell.execDetached([
                "sh", "-c",
                "command -v hyprlock >/dev/null 2>&1 && exec hyprlock || exec loginctl lock-session"
            ]);
            break;
        case "suspend":
            Quickshell.execDetached(["systemctl", "suspend"]);
            break;
        case "logout":
            HyprlandService.exitSession();
            break;
        case "reboot":
            Quickshell.execDetached(["systemctl", "reboot"]);
            break;
        case "shutdown":
            Quickshell.execDetached(["systemctl", "poweroff"]);
            break;
        default:
            console.warn("[SystemActionsService] Unknown power action:", actionId);
            break;
        }
    }

    Process {
        id: keepAwakeProc
        command: [
            "systemd-inhibit",
            "--what=idle:sleep",
            "--who=quickshell-awake",
            "--why=User requested Keep Awake",
            "sleep", "infinity"
        ]
        running: root.keepAwakeEnabled
        onExited: {
            if (root.keepAwakeEnabled)
                root.keepAwakeEnabled = false;
        }
    }

    Process {
        id: nightLightCheckProc
        command: ["pgrep", "-x", "hyprsunset"]
        onExited: code => {
            root.nightLightEnabled = (code === 0);
        }
    }

    Process {
        id: nightLightToggleProc
        onExited: () => {
            nightLightVerifyTimer.restart();
        }
    }

    Timer {
        id: nightLightVerifyTimer
        interval: 150
        repeat: false
        onTriggered: root.refreshNightLight()
    }
}
