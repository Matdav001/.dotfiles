pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property ListModel users: ListModel {}
    property bool loaded: false

    FileView {
        id: passwdFile
        path: "/etc/passwd"
        printErrors: false
        onLoaded: root._parsePasswd(text())
        onLoadFailed: root._ensureFallbackUser()
    }

    function _parsePasswd(content) {
        root.users.clear();
        const lines = (content || "").split("\n");
        for (let i = 0; i < lines.length; ++i) {
            const line = lines[i].trim();
            if (!line || line.startsWith("#"))
                continue;
            const parts = line.split(":");
            if (parts.length < 7)
                continue;
            const username = parts[0];
            const uid = parseInt(parts[2], 10);
            const gecos = (parts[4] || "").split(",")[0].trim();
            const homeDir = parts[5];
            const shell = parts[6];

            if (isNaN(uid) || uid < 1000 || uid >= 60000)
                continue;
            if (shell.endsWith("nologin") || shell.endsWith("false"))
                continue;

            root.users.append({
                "username": username,
                "displayName": gecos.length > 0 ? gecos : username,
                "homeDir": homeDir,
                "avatarPath": "/var/lib/AccountsService/icons/" + username,
                "facePath": homeDir + "/.face",
                "initials": (gecos.length > 0 ? gecos : username).substring(0, 2).toUpperCase()
            });
        }

        root._ensureFallbackUser();
        root.loaded = true;

        if (root.users.count > 0) {
            // Only preselect $USER if it is an actual login user (never the "greeter" service user)
            const envUser = Quickshell.env("USER") || "";
            let targetUser = root.users.get(0).username;
            for (let i = 0; i < root.users.count; ++i) {
                const u = root.users.get(i).username;
                if (GreeterService.selectedUser && u === GreeterService.selectedUser) {
                    targetUser = u;
                    break;
                }
                if (envUser && u === envUser)
                    targetUser = u;
            }
            if (GreeterService.selectedUser !== targetUser)
                GreeterService.selectUser(targetUser);
        }
    }

    function _ensureFallbackUser() {
        if (root.users.count === 0) {
            const fallback = Quickshell.env("USER") || "linux";
            root.users.append({
                "username": fallback,
                "displayName": fallback.charAt(0).toUpperCase() + fallback.slice(1),
                "homeDir": "/home/" + fallback,
                "avatarPath": "/var/lib/AccountsService/icons/" + fallback,
                "facePath": "/home/" + fallback + "/.face",
                "initials": fallback.substring(0, 2).toUpperCase()
            });
        }
    }
}
