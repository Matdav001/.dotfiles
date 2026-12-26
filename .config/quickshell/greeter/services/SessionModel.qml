pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string defaultSessionName: "Hyprland"

    property ListModel sessions: ListModel {}
    property int selectedIndex: 0

    readonly property string selectedName: {
        if (root.sessions.count === 0 || root.selectedIndex < 0 || root.selectedIndex >= root.sessions.count)
            return root.defaultSessionName;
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

    function _stripFieldCodes(execStr) {
        return execStr.replace(/\s+%[fFuUdDnNickvm]/g, "").trim();
    }

    function selectedCommandList() {
        if (root.sessions.count === 0 || root.selectedIndex < 0 || root.selectedIndex >= root.sessions.count)
            return [root.defaultSessionName];
        const raw = root.sessions.get(root.selectedIndex).exec || root.defaultSessionName;
        const execStr = root._stripFieldCodes(raw) || root.defaultSessionName;
        return ["sh", "-c", "exec " + execStr];
    }

    function selectedEnvironmentList() {
        const sType = root.selectedType.toLowerCase();
        const env = ["XDG_SESSION_TYPE=" + sType];
        if (root.sessions.count > 0 && root.selectedIndex >= 0 && root.selectedIndex < root.sessions.count) {
            const dn = (root.sessions.get(root.selectedIndex).desktopNames || "").trim();
            if (dn !== "") {
                const first = dn.split(";")[0].trim();
                env.push("XDG_CURRENT_DESKTOP=" + dn.replace(/;/g, ":").replace(/:$/, ""));
                if (first !== "")
                    env.push("XDG_SESSION_DESKTOP=" + first);
            }
        }
        return env;
    }

    // Properly parse [Desktop Entry] sections using tab delimiter
    Process {
        id: discoverProc
        command: [
            "python3", "-c",
            "import glob, os, shutil, configparser\n"
            + "for base, stype in (('/usr/share/wayland-sessions', 'Wayland'), ('/usr/share/xsessions', 'X11')):\n"
            + "    for path in sorted(glob.glob(os.path.join(base, '*.desktop'))):\n"
            + "        cp = configparser.ConfigParser(interpolation=None)\n"
            + "        try:\n"
            + "            cp.read(path, encoding='utf-8')\n"
            + "        except Exception:\n"
            + "            continue\n"
            + "        if not cp.has_section('Desktop Entry'):\n"
            + "            continue\n"
            + "        sec = cp['Desktop Entry']\n"
            + "        if sec.get('Hidden', '').lower() == 'true' or sec.get('NoDisplay', '').lower() == 'true':\n"
            + "            continue\n"
            + "        try_exec = sec.get('TryExec', '').strip()\n"
            + "        if try_exec and not shutil.which(try_exec):\n"
            + "            continue\n"
            + "        name = sec.get('Name', '').replace('\\t', ' ').strip()\n"
            + "        exec_cmd = sec.get('Exec', '').replace('\\t', ' ').strip()\n"
            + "        desktop_names = sec.get('DesktopNames', '').replace('\\t', ' ').strip()\n"
            + "        if name and exec_cmd:\n"
            + "            print(f'{stype}\\t{name}\\t{exec_cmd}\\t{desktop_names}')\n"
        ]

        onStarted: {
            root.sessions.clear();
            root.selectedIndex = 0;
        }

        stdout: SplitParser {
            onRead: line => {
                const parts = line.split("\t");
                if (parts.length < 3)
                    return;
                root.sessions.append({
                    "sessionType": parts[0].trim(),
                    "name": parts[1].trim(),
                    "exec": parts[2].trim(),
                    "desktopNames": parts.length >= 4 ? parts[3].trim() : ""
                });
            }
        }

        onExited: {
            if (root.sessions.count === 0) {
                root.sessions.append({
                    "sessionType": "Wayland",
                    "name": root.defaultSessionName,
                    "exec": root.defaultSessionName,
                    "desktopNames": root.defaultSessionName
                });
            }
            const pref = root.defaultSessionName.toLowerCase();
            root.selectedIndex = 0;
            for (let i = 0; i < root.sessions.count; ++i) {
                if (root.sessions.get(i).name.toLowerCase().includes(pref)) {
                    root.selectedIndex = i;
                    break;
                }
            }
        }
    }
}
