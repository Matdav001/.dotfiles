pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string pendingAction: "" // "" | "suspend" | "reboot" | "poweroff"

    function requestAction(action) {
        if (root.pendingAction === action) {
            root.executeAction(action);
        } else {
            root.pendingAction = action;
            resetTimer.restart();
        }
    }

    function cancelPending() {
        root.pendingAction = "";
        resetTimer.stop();
    }

    function executeAction(action) {
        root.pendingAction = "";
        resetTimer.stop();
        if (powerProc.running)
            return;
        switch (action) {
        case "suspend":
            powerProc.command = ["systemctl", "suspend"];
            powerProc.running = true;
            break;
        case "reboot":
            powerProc.command = ["systemctl", "reboot"];
            powerProc.running = true;
            break;
        case "poweroff":
            powerProc.command = ["systemctl", "poweroff"];
            powerProc.running = true;
            break;
        }
    }

    Process {
        id: powerProc
        onExited: code => {
            if (code !== 0)
                GreeterService.errorMessage = "Power action failed (exit " + code + ")";
        }
    }

    Timer {
        id: resetTimer
        interval: 4000
        repeat: false
        onTriggered: root.pendingAction = ""
    }
}
