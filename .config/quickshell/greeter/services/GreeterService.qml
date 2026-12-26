pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Greetd

Singleton {
    id: root

    // True when connected to a real greetd socket ($GREETD_SOCK)
    readonly property bool isLiveGreetd: Greetd.available

    // Authentication state machine
    property string selectedUser: ""
    property string promptText: "Enter password"
    property bool echoResponse: false
    property bool authenticating: false
    property bool launching: false
    property string errorMessage: ""
    property int failureCounter: 0   // Increments on failure to trigger shake animation

    signal clearInputRequested()

    // Pending password / cancel handshake state
    property string _pendingSecret: ""
    property bool _hasPendingSecret: false
    property bool _cancelling: false
    property bool _restartAfterCancel: false

    function _resetAuthTransient() {
        mockAuthTimer.stop();
        mockAuthTimer.submittedSecret = "";
        root._pendingSecret = "";
        root._hasPendingSecret = false;
        root.echoResponse = false;
        root.promptText = "Enter password";
        root.authenticating = false;
    }

    function selectUser(username) {
        if (!username || username === root.selectedUser || root.launching)
            return;
        root.selectedUser = username;
        root.errorMessage = "";
        root._resetAuthTransient();
        root.clearInputRequested();
        if (root.isLiveGreetd && Greetd.state !== GreetdState.Inactive) {
            root._cancelling = true;
            root._restartAfterCancel = false;
            Greetd.cancelSession();
        }
    }

    function authenticate(secret) {
        if (root.launching || root.authenticating || !root.selectedUser)
            return;

        root.errorMessage = "";

        // Standalone preview mode (when running `qs -c greeter` inside a normal desktop session)
        if (!root.isLiveGreetd) {
            root.authenticating = true;
            mockAuthTimer.submittedSecret = secret;
            mockAuthTimer.restart();
            return;
        }

        if (root._cancelling) {
            root._pendingSecret = secret;
            root._hasPendingSecret = true;
            root._restartAfterCancel = true;
            root.authenticating = true;
            return;
        }

        root.authenticating = true;
        if (Greetd.state === GreetdState.Inactive) {
            root._pendingSecret = secret;
            root._hasPendingSecret = true;
            Greetd.createSession(root.selectedUser);
        } else if (Greetd.state === GreetdState.Authenticating) {
            Greetd.respond(secret);
        } else if (Greetd.state === GreetdState.ReadyToLaunch) {
            root._launchSelectedSession();
        }
    }

    function cancel() {
        if (root.launching)
            return;
        root._resetAuthTransient();
        root.errorMessage = "";
        root.clearInputRequested();
        if (root.isLiveGreetd && Greetd.state !== GreetdState.Inactive) {
            root._cancelling = true;
            root._restartAfterCancel = false;
            Greetd.cancelSession();
        }
    }

    function _launchSelectedSession() {
        root.launching = true;
        root.authenticating = false;
        const cmd = SessionModel.selectedCommandList();
        const env = SessionModel.selectedEnvironmentList();
        if (root.isLiveGreetd) {
            Greetd.launch(cmd, env, true);
        }
    }

    Connections {
        target: Greetd
        enabled: root.isLiveGreetd

        function onStateChanged() {
            if (Greetd.state === GreetdState.Inactive && root._cancelling) {
                root._cancelling = false;
                if (root._restartAfterCancel && root._hasPendingSecret && root.selectedUser) {
                    root._restartAfterCancel = false;
                    Greetd.createSession(root.selectedUser);
                } else {
                    root._restartAfterCancel = false;
                }
            }
        }

        function onAuthMessage(message, error, responseRequired, echoResponse) {
            root.echoResponse = echoResponse;
            if (error) {
                root.errorMessage = message;
            } else if (message && message.trim().length > 0) {
                root.promptText = message.trim();
            }

            if (responseRequired && root._hasPendingSecret) {
                const secret = root._pendingSecret;
                root._pendingSecret = "";
                root._hasPendingSecret = false;
                Greetd.respond(secret);
            } else if (!responseRequired) {
                Greetd.respond("");
            } else {
                // Multi-step interactive PAM prompt: clear previous input before asking again
                root.authenticating = false;
                root.clearInputRequested();
            }
        }

        function onAuthFailure(message) {
            root._resetAuthTransient();
            root.errorMessage = message || "Authentication failed";
            root.failureCounter += 1;
            if (Greetd.state !== GreetdState.Inactive) {
                root._cancelling = true;
                root._restartAfterCancel = false;
                Greetd.cancelSession();
            }
        }

        function onReadyToLaunch() {
            root._pendingSecret = "";
            root._hasPendingSecret = false;
            root._launchSelectedSession();
        }

        function onError(err) {
            root._resetAuthTransient();
            root.launching = false;
            root.errorMessage = err || "Greetd error";
            root.failureCounter += 1;
        }
    }

    // Mock timer used only when previewing outside of greetd (`!Greetd.available`)
    Timer {
        id: mockAuthTimer
        interval: 600
        repeat: false
        property string submittedSecret: ""
        onTriggered: {
            const secret = submittedSecret;
            submittedSecret = "";
            root.authenticating = false;
            if (secret === "" || secret === "wrong") {
                root.errorMessage = "Invalid password (preview mode: enter any non-empty password)";
                root.failureCounter += 1;
            } else {
                root.launching = true;
                previewQuitTimer.restart();
            }
        }
    }

    Timer {
        id: previewQuitTimer
        interval: 900
        repeat: false
        onTriggered: Qt.quit()
    }
}
