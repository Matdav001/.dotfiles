import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../common"
import "../../common/components"
import "../../services"
// Required so Quickshell's qs:@ interceptor registers sibling types for dynamically loaded popups
import "../controlcenter"
import "popups"

PanelWindow {
    id: root

    screen: ShellState.activeMenuScreen || (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)

    WlrLayershell.namespace: "quickshell-bar-submenus"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.anyOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusiveZone: 0

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"

    property bool _entered: false
    property bool _heightReady: false
    readonly property real effectiveWidth: root.width > 0 ? root.width : (root.screen ? root.screen.width : 0)
    readonly property real effectiveHeight: root.height > 0 ? root.height : (root.screen ? root.screen.height : 0)
    readonly property bool _geometryReady: root.effectiveWidth > 0 && root.effectiveHeight > 0 && popupLoader.item !== null
    readonly property bool anyOpen: ShellState.activeBarMenu !== ""
    readonly property bool isOpen: root._entered && root.anyOpen && root._geometryReady

    Timer {
        id: readyTimer
        interval: 32
        repeat: false
        onTriggered: {
            if (root._entered && root.anyOpen && root._geometryReady && popupCard.height > 0)
                root._heightReady = true;
        }
    }

    function _armHeightReady() {
        if (root._heightReady || !root._entered || !root.anyOpen || !root._geometryReady || popupCard.height <= 0)
            return;
        readyTimer.restart();
    }

    onEffectiveWidthChanged: root._armHeightReady()

    // Retain last menu ID during close fade-out so the card animates out cleanly
    property string displayedMenu: ShellState.activeBarMenu

    readonly property var _menuSources: ({
        controlcenter: "../controlcenter/ControlCenter.qml",
        media: "popups/MediaPopup.qml",
        calendar: "popups/CalendarPopup.qml",
        power: "popups/PowerPopup.qml",
        network: "popups/NetworkPopup.qml",
        bluetooth: "popups/BluetoothPopup.qml",
        audio: "popups/AudioPopup.qml",
        battery: "popups/BatteryPopup.qml",
        sysinfo: "popups/SystemMonitorPopup.qml",
        windows: "popups/WindowSwitcherPopup.qml",
        clipboard: "popups/ClipboardPopup.qml",
        tools: "popups/ToolsPopup.qml",
        traymenu: "popups/TrayMenuPopup.qml"
    })

    Component.onCompleted: Qt.callLater(() => {
        root._entered = true;
        root._armHeightReady();
    })

    Connections {
        target: ShellState
        function onActiveBarMenuChanged() {
            if (ShellState.activeBarMenu !== "") {
                root.displayedMenu = ShellState.activeBarMenu;
                root._armHeightReady();
            } else {
                readyTimer.stop();
                root._heightReady = false;
            }
        }
    }

    function popupX(menuWidth, anchorX, fallbackSection) {
        const w = root.effectiveWidth;
        const margin = Theme.spacing.barMarginHorizontal;
        const maxX = Math.max(margin, w - menuWidth - margin);
        if (anchorX >= 0)
            return Math.max(margin, Math.min(maxX, Math.round(anchorX - menuWidth / 2)));
        if (fallbackSection === "left")
            return margin;
        if (fallbackSection === "center")
            return Math.round((w - menuWidth) / 2);
        return maxX;
    }

    mask: Region {
        item: root.anyOpen ? scrimMouseArea : null
    }

    FocusScope {
        id: popupFocusScope
        anchors.fill: parent
        focus: root.anyOpen
        Keys.onEscapePressed: event => {
            if (popupLoader.item && typeof popupLoader.item.handleEscape === "function" && popupLoader.item.handleEscape()) {
                event.accepted = true;
                return;
            }
            ShellState.closeAllPopups();
            event.accepted = true;
        }

        // Click-outside scrim dismissal
        MouseArea {
            id: scrimMouseArea
            anchors.fill: parent
            enabled: root.anyOpen
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: ShellState.closeAllPopups()
        }

        ExpressiveSurface {
            id: popupCard

            property string _cachedSection: "right"
            property real _cachedAnchorX: -1
            property real _cachedWidth: 300
            property real _cachedHeight: 0

            readonly property string section: popupLoader.item ? popupLoader.item.anchorSection : _cachedSection
            readonly property real targetAnchorX: popupLoader.item ? popupLoader.item.anchorX : _cachedAnchorX
            readonly property real targetWidth: popupLoader.item ? popupLoader.item.popupWidth : _cachedWidth
            readonly property real targetHeight: (popupLoader.item && root.effectiveHeight > 0)
                ? Math.min(root.effectiveHeight - 24, popupLoader.item.implicitHeight)
                : _cachedHeight

            onSectionChanged: {
                if (popupLoader.item)
                    _cachedSection = section;
            }
            onTargetAnchorXChanged: {
                if (popupLoader.item)
                    _cachedAnchorX = targetAnchorX;
            }
            onTargetWidthChanged: {
                if (popupLoader.item)
                    _cachedWidth = targetWidth;
            }
            onTargetHeightChanged: {
                if (popupLoader.item && root.effectiveHeight > 0)
                    _cachedHeight = targetHeight;
            }

            x: root.effectiveWidth > 0 ? root.popupX(targetWidth, targetAnchorX, section) : 0
            y: root.isOpen ? 8 : -6
            width: targetWidth
            height: targetHeight
            onHeightChanged: root._armHeightReady()
            clip: true

            visible: opacity > 0.01 && popupLoader.item !== null
            opacity: root.isOpen ? 1.0 : 0.0
            scale: root.isOpen ? 1.0 : 0.90
            transformOrigin: section === "left"
                ? Item.TopLeft
                : (section === "center" ? Item.Top : Item.TopRight)

            baseRadius: Theme.shape.extraLarge
            surfaceColor: Theme.color.surfaceContainer
            outlineColor: Theme.withAlpha(Theme.color.outlineVariant, 0.55)
            outlineWidth: 1

            // Swallow clicks inside the popup card so they don't hit the scrim MouseArea
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            }

            Behavior on x {
                enabled: root._heightReady && Theme.motion.enabled
                SpatialSpring { speed: "default" }
            }
            Behavior on y {
                enabled: Theme.motion.enabled
                SpatialSpring { speed: "fast" }
            }
            Behavior on width {
                enabled: root._heightReady && Theme.motion.enabled
                SpatialSpring { speed: "default" }
            }
            Behavior on height {
                enabled: root._heightReady && Theme.motion.enabled
                SpatialSpring { speed: "default" }
            }
            Behavior on scale {
                enabled: Theme.motion.enabled
                SpatialSpring { speed: "fast" }
            }
            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.motion.enabled ? (root.isOpen ? 150 : 200) : 0
                    easing.type: root.isOpen ? Easing.OutCubic : Easing.InCubic
                }
            }

            Flickable {
                anchors.fill: parent
                contentWidth: width
                contentHeight: popupLoader.item ? popupLoader.item.implicitHeight : 0
                interactive: contentHeight > height
                clip: true
                boundsBehavior: Flickable.DragOverBounds

                Loader {
                    id: popupLoader
                    width: parent.width
                    source: root._menuSources[root.displayedMenu] || ""
                    onLoaded: {
                        if (item && item.hasOwnProperty("isOpen"))
                            item.isOpen = Qt.binding(() => root.isOpen);
                        root._armHeightReady();
                    }
                }
            }
        }
    }
}
