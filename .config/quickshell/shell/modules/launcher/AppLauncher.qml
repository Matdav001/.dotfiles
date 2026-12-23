import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../common"
import "../../common/components"
import "../../services"

PanelWindow {
    id: root

    screen: ShellState.activeLauncherScreen || (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)

    WlrLayershell.namespace: "quickshell-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: ShellState.launcherOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusiveZone: 0

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"

    property bool _entered: false
    readonly property bool isOpen: root._entered && ShellState.launcherOpen

    property string query: ""
    property string selectedCategory: "All"
    property int selectedIndex: 0

    readonly property var categories: [
        { id: "All", label: "All" },
        { id: "Development", label: "Dev" },
        { id: "Network", label: "Internet" },
        { id: "AudioVideo", label: "Media" },
        { id: "System", label: "System" },
        { id: "Utility", label: "Utilities" }
    ]

    Component.onCompleted: Qt.callLater(() => {
        root._entered = true;
        if (ShellState.launcherOpen)
            searchInput.forceActiveFocus();
    })

    Connections {
        target: ShellState
        function onLauncherOpenChanged() {
            if (ShellState.launcherOpen) {
                root.query = "";
                root.selectedCategory = "All";
                root.selectedIndex = 0;
                searchInput.text = "";
                Qt.callLater(() => searchInput.forceActiveFocus());
            }
        }
    }

    // Safe inline calculator for expressions like "2+2", "= 1920/16", "(12*4)+8"
    readonly property string calcResult: {
        let expr = root.query.trim();
        if (expr.startsWith("="))
            expr = expr.substring(1).trim();
        if (expr.length < 2)
            return "";
        if (!/^[0-9+\-*/().%\s]+$/.test(expr))
            return "";
        if (!/[+\-*/%]/.test(expr))
            return "";
        try {
            const val = Function("\"use strict\"; return (" + expr + ");")();
            if (typeof val === "number" && Number.isFinite(val)) {
                const rounded = Math.round(val * 1000000) / 1000000;
                return String(rounded);
            }
        } catch (e) {
            return "";
        }
        return "";
    }

    readonly property bool isCommandMode: root.query.trim().startsWith(">")
    readonly property string commandText: root.isCommandMode ? root.query.trim().substring(1).trim() : ""

    function _matchesCategory(entry, cat) {
        if (cat === "All")
            return true;
        const cats = entry.categories || [];
        for (let i = 0; i < cats.length; ++i) {
            const c = String(cats[i]);
            if (c === cat)
                return true;
            if (cat === "AudioVideo" && (c === "Audio" || c === "Video" || c === "Graphics"))
                return true;
            if (cat === "System" && (c === "Settings" || c === "System"))
                return true;
        }
        return false;
    }

    function _scoreEntry(entry, qLower) {
        const name = (entry.name || "").toLowerCase();
        const generic = (entry.genericName || "").toLowerCase();
        const comment = (entry.comment || "").toLowerCase();
        const kws = entry.keywords ? entry.keywords.join(" ").toLowerCase() : "";

        if (name === qLower) return 1000;
        if (name.startsWith(qLower)) return 800 - name.length;
        const nameIdx = name.indexOf(qLower);
        if (nameIdx !== -1) return 600 - nameIdx;
        if (generic.startsWith(qLower)) return 450;
        if (generic.indexOf(qLower) !== -1) return 350;
        if (kws.indexOf(qLower) !== -1) return 250;
        if (comment.indexOf(qLower) !== -1) return 150;

        // Fuzzy subsequence match on app name
        let qi = 0;
        for (let i = 0; i < name.length && qi < qLower.length; ++i) {
            if (name[i] === qLower[qi])
                qi++;
        }
        if (qi === qLower.length)
            return 80 - (name.length - qLower.length);
        return 0;
    }

    readonly property var filteredApps: {
        if (root.isCommandMode)
            return [];
        const list = DesktopEntries.applications ? DesktopEntries.applications.values : [];
        const q = root.query.trim().toLowerCase();
        const scored = [];
        for (let i = 0; i < list.length; ++i) {
            const entry = list[i];
            if (!entry || entry.noDisplay || !entry.name)
                continue;
            if (q === "") {
                if (!root._matchesCategory(entry, root.selectedCategory))
                    continue;
                scored.push({ entry: entry, score: 0 });
            } else {
                const sc = root._scoreEntry(entry, q);
                if (sc > 0)
                    scored.push({ entry: entry, score: sc });
            }
        }
        if (q === "") {
            scored.sort((a, b) => (a.entry.name || "").localeCompare(b.entry.name || ""));
        } else {
            scored.sort((a, b) => (b.score - a.score) || (a.entry.name || "").localeCompare(b.entry.name || ""));
        }
        return scored.slice(0, 60).map(item => item.entry);
    }

    onFilteredAppsChanged: {
        if (root.selectedIndex >= root.filteredApps.length)
            root.selectedIndex = Math.max(0, root.filteredApps.length - 1);
    }

    function launchEntry(entry) {
        if (!entry)
            return;
        ShellState.launcherOpen = false;
        entry.execute();
    }

    function runShellCommand(cmd) {
        if (!cmd)
            return;
        ShellState.launcherOpen = false;
        Quickshell.execDetached(["sh", "-c", cmd]);
    }

    function activateCurrent() {
        if (root.calcResult !== "") {
            ClipboardService.copyText(root.calcResult);
            ShellState.launcherOpen = false;
            return;
        }
        if (root.isCommandMode) {
            root.runShellCommand(root.commandText);
            return;
        }
        if (root.filteredApps.length > 0) {
            const idx = Math.max(0, Math.min(root.filteredApps.length - 1, root.selectedIndex));
            root.launchEntry(root.filteredApps[idx]);
            return;
        }
        if (root.query.trim() !== "")
            root.runShellCommand(root.query.trim());
    }

    function moveSelection(delta) {
        const count = root.filteredApps.length;
        if (count <= 0)
            return;
        root.selectedIndex = Math.max(0, Math.min(count - 1, root.selectedIndex + delta));
        appListView.positionViewAtIndex(root.selectedIndex, ListView.Contain);
    }

    mask: Region {
        item: ShellState.launcherOpen ? scrimRect : null
    }

    // Dimmed backdrop scrim
    Rectangle {
        id: scrimRect
        anchors.fill: parent
        color: Theme.withAlpha(Theme.color.scrim, root.isOpen ? 0.38 : 0.0)

        Behavior on color {
            ColorAnimation {
                duration: Theme.motion.enabled ? 180 : 0
                easing.type: Easing.OutCubic
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: ShellState.launcherOpen
            onClicked: ShellState.launcherOpen = false
        }
    }

    // Centered Rofi-style M3 Expressive Launcher Modal
    ExpressiveSurface {
        id: modalCard

        width: Math.min(580, root.width > 0 ? root.width - 32 : 580)
        height: Math.min(560, root.height > 0 ? root.height - 80 : 560)
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.isOpen
            ? Math.max(48, Math.round(((root.height > 0 ? root.height : 900) - height) * 0.36))
            : Math.max(32, Math.round(((root.height > 0 ? root.height : 900) - height) * 0.36) - 18)

        visible: opacity > 0.01
        opacity: root.isOpen ? 1.0 : 0.0
        scale: root.isOpen ? 1.0 : 0.93
        transformOrigin: Item.Center
        clip: true

        baseRadius: Theme.shape.extraLarge
        surfaceColor: Theme.color.surfaceContainer
        outlineColor: Theme.withAlpha(Theme.color.outlineVariant, 0.55)
        outlineWidth: 1

        Behavior on y { SpatialSpring { speed: "fast" } }
        Behavior on scale { SpatialSpring { speed: "fast" } }
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.motion.enabled ? (root.isOpen ? 150 : 180) : 0
                easing.type: root.isOpen ? Easing.OutCubic : Easing.InCubic
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.spacing.lg
            spacing: Theme.spacing.md

            // Search bar
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 48
                radius: Theme.shape.full
                color: Theme.color.surfaceContainerHigh
                border.width: searchInput.activeFocus ? 2 : 1
                border.color: searchInput.activeFocus ? Theme.color.primary : Theme.withAlpha(Theme.color.outlineVariant, 0.45)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacing.md
                    anchors.rightMargin: Theme.spacing.sm
                    spacing: Theme.spacing.sm

                    MaterialSymbol {
                        icon: root.isCommandMode ? "terminal" : (root.calcResult !== "" ? "calculate" : "search")
                        iconSize: 20
                        color: Theme.color.primary
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: searchInput.text.length === 0
                            text: "Search apps, calculate (= 2+2), or run (> cmd)..."
                            color: Theme.withAlpha(Theme.color.onSurfaceVariant, 0.7)
                            font.family: Theme.typography.bodyMedium.family
                            font.pixelSize: Theme.typography.bodyMedium.size
                        }

                        TextInput {
                            id: searchInput
                            anchors.fill: parent
                            verticalAlignment: TextInput.AlignVCenter
                            color: Theme.color.onSurface
                            selectionColor: Theme.color.primaryContainer
                            selectedTextColor: Theme.color.onPrimaryContainer
                            font.family: Theme.typography.bodyLarge.family
                            font.pixelSize: Theme.typography.bodyLarge.size
                            clip: true

                            onTextChanged: {
                                root.query = text;
                                root.selectedIndex = 0;
                            }

                            Keys.onEscapePressed: event => {
                                ShellState.launcherOpen = false;
                                event.accepted = true;
                            }
                            Keys.onReturnPressed: event => {
                                root.activateCurrent();
                                event.accepted = true;
                            }
                            Keys.onEnterPressed: event => {
                                root.activateCurrent();
                                event.accepted = true;
                            }
                            Keys.onUpPressed: event => {
                                root.moveSelection(-1);
                                event.accepted = true;
                            }
                            Keys.onDownPressed: event => {
                                root.moveSelection(1);
                                event.accepted = true;
                            }
                            Keys.onPressed: event => {
                                if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_J) {
                                    root.moveSelection(1);
                                    event.accepted = true;
                                } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_K) {
                                    root.moveSelection(-1);
                                    event.accepted = true;
                                } else if (event.key === Qt.Key_PageDown) {
                                    root.moveSelection(5);
                                    event.accepted = true;
                                } else if (event.key === Qt.Key_PageUp) {
                                    root.moveSelection(-5);
                                    event.accepted = true;
                                } else if (event.key === Qt.Key_Tab) {
                                    root.moveSelection(1);
                                    event.accepted = true;
                                }
                            }
                        }
                    }

                    ExpressiveIconButton {
                        visible: searchInput.text.length > 0
                        size: 28
                        iconSize: 16
                        sizeSpec: "xs"
                        variant: "standard"
                        icon: "close"
                        onClicked: {
                            searchInput.text = "";
                            searchInput.forceActiveFocus();
                        }
                    }

                    Rectangle {
                        visible: !root.isCommandMode && root.calcResult === ""
                        implicitHeight: 22
                        implicitWidth: matchBadgeText.implicitWidth + 12
                        radius: Theme.shape.full
                        color: Theme.color.surfaceContainerHighest

                        Text {
                            id: matchBadgeText
                            anchors.centerIn: parent
                            text: root.filteredApps.length.toString()
                            color: Theme.color.onSurfaceVariant
                            font.family: Theme.typography.labelSmall.family
                            font.pixelSize: Theme.typography.labelSmall.size
                            font.features: Theme.typography.tabularNums
                        }
                    }
                }
            }

            // Category filter chips (when search is empty)
            RowLayout {
                visible: root.query.trim() === ""
                Layout.fillWidth: true
                spacing: Theme.spacing.xs

                Repeater {
                    model: root.categories

                    delegate: ExpressiveSurface {
                        required property var modelData
                        readonly property bool isSelected: root.selectedCategory === modelData.id

                        interactive: true
                        active: isSelected
                        implicitHeight: 28
                        implicitWidth: catLabel.implicitWidth + 20
                        baseRadius: Theme.shape.full
                        activeRadius: Theme.shape.small
                        surfaceColor: isSelected ? Theme.color.secondaryContainer : Theme.color.surfaceContainerLow
                        stateColor: isSelected ? Theme.color.onSecondaryContainer : Theme.color.onSurfaceVariant

                        onClicked: {
                            root.selectedCategory = modelData.id;
                            root.selectedIndex = 0;
                            searchInput.forceActiveFocus();
                        }

                        Text {
                            id: catLabel
                            anchors.centerIn: parent
                            text: modelData.label
                            color: isSelected ? Theme.color.onSecondaryContainer : Theme.color.onSurfaceVariant
                            font.family: Theme.typography.labelMedium.family
                            font.pixelSize: Theme.typography.labelMedium.size
                            font.weight: isSelected ? Font.Bold : Font.Medium
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            // Live Calculator result card
            ExpressiveSurface {
                visible: root.calcResult !== ""
                Layout.fillWidth: true
                implicitHeight: 62
                interactive: true
                baseRadius: Theme.shape.large
                surfaceColor: Theme.color.primaryContainer
                stateColor: Theme.color.onPrimaryContainer
                onClicked: root.activateCurrent()

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacing.md
                    anchors.rightMargin: Theme.spacing.md
                    spacing: Theme.spacing.md

                    MaterialSymbol {
                        icon: "calculate"
                        iconSize: 24
                        color: Theme.color.onPrimaryContainer
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        Text {
                            text: "= " + root.calcResult
                            color: Theme.color.onPrimaryContainer
                            font.family: Theme.typography.titleLarge.family
                            font.pixelSize: Theme.typography.titleLarge.size
                            font.weight: Font.Bold
                            font.features: Theme.typography.tabularNums
                        }

                        Text {
                            text: "Press Enter or click to copy result"
                            color: Theme.withAlpha(Theme.color.onPrimaryContainer, 0.8)
                            font.family: Theme.typography.labelSmall.family
                            font.pixelSize: Theme.typography.labelSmall.size
                        }
                    }

                    MaterialSymbol {
                        icon: "content_copy"
                        iconSize: 18
                        color: Theme.color.onPrimaryContainer
                    }
                }
            }

            // Shell command runner card
            ExpressiveSurface {
                visible: root.isCommandMode || (root.query.trim() !== "" && root.filteredApps.length === 0 && root.calcResult === "")
                Layout.fillWidth: true
                implicitHeight: 56
                interactive: true
                baseRadius: Theme.shape.large
                surfaceColor: Theme.color.secondaryContainer
                stateColor: Theme.color.onSecondaryContainer
                onClicked: root.activateCurrent()

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacing.md
                    anchors.rightMargin: Theme.spacing.md
                    spacing: Theme.spacing.md

                    MaterialSymbol {
                        icon: "terminal"
                        iconSize: 22
                        color: Theme.color.onSecondaryContainer
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: "Run: " + (root.isCommandMode ? (root.commandText || "...") : root.query.trim())
                            color: Theme.color.onSecondaryContainer
                            font.family: Theme.typography.titleSmall.family
                            font.pixelSize: Theme.typography.titleSmall.size
                            font.weight: Font.Bold
                        }

                        Text {
                            text: "Press Enter to execute shell command"
                            color: Theme.withAlpha(Theme.color.onSecondaryContainer, 0.8)
                            font.family: Theme.typography.labelSmall.family
                            font.pixelSize: Theme.typography.labelSmall.size
                        }
                    }

                    MaterialSymbol {
                        icon: "rocket_launch"
                        iconSize: 18
                        color: Theme.color.onSecondaryContainer
                    }
                }
            }

            // Application results list
            ListView {
                id: appListView
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: Theme.spacing.xs
                boundsBehavior: Flickable.DragOverBounds
                model: root.filteredApps

                delegate: ExpressiveSurface {
                    id: appRow
                    required property var modelData
                    required property int index
                    readonly property bool isCurrent: root.selectedIndex === index

                    width: appListView.width
                    implicitHeight: 52
                    interactive: true
                    active: isCurrent
                    baseRadius: Theme.shape.large
                    activeRadius: Theme.shape.large
                    surfaceColor: isCurrent ? Theme.color.secondaryContainer : "transparent"
                    stateColor: isCurrent ? Theme.color.onSecondaryContainer : Theme.color.onSurface

                    onClicked: root.launchEntry(modelData)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacing.sm
                        anchors.rightMargin: Theme.spacing.md
                        spacing: Theme.spacing.md

                        // App icon container
                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 36
                            implicitHeight: 36
                            radius: Theme.shape.medium
                            color: isCurrent ? Theme.color.primaryContainer : Theme.color.surfaceContainerHigh

                            Image {
                                id: appIconImg
                                anchors.centerIn: parent
                                width: 24
                                height: 24
                                sourceSize.width: 48
                                sourceSize.height: 48
                                asynchronous: true
                                smooth: true
                                source: (modelData && modelData.icon) ? Quickshell.iconPath(modelData.icon, true) : ""
                                visible: status === Image.Ready
                            }

                            MaterialSymbol {
                                anchors.centerIn: parent
                                visible: appIconImg.status !== Image.Ready
                                icon: "apps"
                                iconSize: 18
                                color: isCurrent ? Theme.color.onPrimaryContainer : Theme.color.onSurfaceVariant
                            }
                        }

                        // App name + description
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 1

                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                text: modelData ? modelData.name : ""
                                color: isCurrent ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                                font.family: Theme.typography.titleSmall.family
                                font.pixelSize: Theme.typography.titleSmall.size
                                font.weight: isCurrent ? Font.Bold : Font.Medium
                            }

                            Text {
                                Layout.fillWidth: true
                                visible: text !== ""
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                text: modelData ? (modelData.comment || modelData.genericName || "") : ""
                                color: isCurrent
                                    ? Theme.withAlpha(Theme.color.onSecondaryContainer, 0.8)
                                    : Theme.color.onSurfaceVariant
                                font.family: Theme.typography.bodySmall.family
                                font.pixelSize: Theme.typography.bodySmall.size
                            }
                        }

                        MaterialSymbol {
                            visible: isCurrent
                            icon: "arrow_forward"
                            iconSize: 16
                            color: Theme.color.onSecondaryContainer
                        }
                    }
                }
            }
        }
    }
}
