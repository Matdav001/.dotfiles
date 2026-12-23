pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property ListModel sessions: ListModel {}
    property int selectedIndex: 0

    readonly property string selectedName: {
        if (root.sessions.count === 0 || root.selectedIndex < 0 || root.selectedIndex >= root.sessions.count)
            return "Hyprland";
        return root.sessions.get(root.selectedIndex).name;
    }

    readonly property string selectedType: {
        if (root.sessions.count === 0 || root.selectedIndex < 0 || root.selectedIndex >= root.sessions.count)
            return "Wayland";
        return root.sessions.get(root.selectedIndex).sessionType;
    }

    Component.onCompleted: discoverProc.running = true

    function selectSession(index) {
        if (index >= 0 && index < root.sessions.count)
            root.selectedIndex = index;
    }

    function selectedCommandList() {
        if (root.sessions.count === 0 || root.selectedIndex < 0 || root.selectedIndex >= root.sessions.count)
            return ["Hyprland"];
        const execStr = root.sessions.get(root.selectedIndex).exec || "Hyprland";
        return ["sh", "-c", execStr];
    }

    function selectedEnvironmentList() {
        const sType = root.selectedType.toLowerCase();
        return [
            "XDG_SESSION_TYPE=" + sType
        ];
    }

    // Parse /usr/share/wayland-sessions/*.desktop and /usr/share/xsessions/*.desktop
    Process {
        id: discoverProc
        command: [
            "sh", "-c",
            "for f in /usr/share/wayland-sessions/*.desktop /usr/share/xsessions/*.desktop; do " +
            "[ -f \"$f\" ] || continue; " +
            "type='Wayland'; case \"$f\" in *xsessions*) type='X11';; esac; " +
            "name=$(grep -m1 '^Name=' \"$f\" | cut -d= -f2-); " +
            "exec=$(grep -m1 '^Exec=' \"$f\" | cut -d= -f2-); " +
            "[ -n \"$name\" ] && [ -n \"$exec\" ] && printf '%s|%s|%s\\n' \"$type\" \"$name\" \"$exec\"; " +
            "done"
        ]

        onStarted: root.sessions.clear()

        stdout: SplitParser {
            onRead: line => {
                const parts = line.trim().split("|");
                if (parts.length < 3)
                    return;
                const sType = parts[0];
                const sName = parts[1];
                const sExec = parts.slice(2).join("|");
                root.sessions.append({
                    "sessionType": sType,
                    "name": sName,
                    "exec": sExec
                });
            }
        }

        onExited: {
            if (root.sessions.count === 0) {
                root.sessions.append({
                    "sessionType": "Wayland",
                    "name": "Hyprland",
                    "exec": "Hyprland"
                });
            }
            // Prefer Hyprland by default if present
            for (let i = 0; i < root.sessions.count; ++i) {
                if (root.sessions.get(i).name.toLowerCase().includes("hyprland")) {
                    root.selectedIndex = i;
                    break;
                }
            }
        }
    }
}
