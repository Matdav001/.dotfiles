import QtQuick
import ".."

// Material 3 Expressive Surface / Container
// Resolves "Full" (9999) to actual geometric half-dimension (Math.min(width, height) / 2) BEFORE animating,
// and drives corner morphing with Theme-controlled SpatialSpring (clamped >= 0).
Rectangle {
    id: root

    // Surface styling
    property color surfaceColor: Theme.color.surfaceContainer
    property color stateColor: Theme.color.onSurface
    property color outlineColor: "transparent"
    property int outlineWidth: 0

    // M3 Expressive shape morphing tokens:
    // - baseRadius: resting unselected shape (Round = Theme.shape.full, or Square = 12/16/28)
    // - activeRadius: selected/toggled shape (Square if base is Round; Round if base is Square)
    // - pressedRadius: pressed state shape (8dp for XS/S, 12dp for M, 16dp for L/XL)
    property real baseRadius: Theme.shape.large
    property real activeRadius: baseRadius
    property real pressedRadius: baseRadius
    property string morphSpeed: "fast" // "fast" | "default" | "slow"

    property bool active: false
    property bool interactive: false
    property bool disabled: false
    property bool acceptWheel: false
    property bool acceptRightClick: false

    readonly property bool _effectivelyDisabled: root.disabled || !root.enabled

    property bool _layoutReady: false
    readonly property bool layoutReady: root._layoutReady

    function _armLayoutReady() {
        if (root._layoutReady || !root.visible || root.width <= 0 || root.height <= 0)
            return;
        layoutReadyTimer.restart();
    }

    Timer {
        id: layoutReadyTimer
        interval: 0
        repeat: false
        onTriggered: {
            if (root.visible && root.width > 0 && root.height > 0)
                root._layoutReady = true;
        }
    }

    Component.onCompleted: root._armLayoutReady()
    onVisibleChanged: {
        if (!root.visible) {
            layoutReadyTimer.stop();
            root._layoutReady = false;
        } else {
            root._armLayoutReady();
        }
    }
    onWidthChanged: root._armLayoutReady()
    onHeightChanged: root._armLayoutReady()

    activeFocusOnTab: root.interactive && !root._effectivelyDisabled

    // Expose interaction state
    readonly property bool hovered: mouseLoader.item ? mouseLoader.item.containsMouse : false
    readonly property bool pressed: mouseLoader.item ? mouseLoader.item.pressed : false

    signal clicked(var mouse)
    signal rightClicked(var mouse)
    signal wheelScrolled(var wheel)

    Keys.onReturnPressed: event => {
        if (root.interactive && !root._effectivelyDisabled) {
            root.clicked(null);
            event.accepted = true;
        }
    }
    Keys.onEnterPressed: event => {
        if (root.interactive && !root._effectivelyDisabled) {
            root.clicked(null);
            event.accepted = true;
        }
    }
    Keys.onSpacePressed: event => {
        if (root.interactive && !root._effectivelyDisabled) {
            root.clicked(null);
            event.accepted = true;
        }
    }

    color: root.surfaceColor
    border.color: root.outlineColor
    border.width: root.outlineWidth

    // Resolve "Full" (9999) to actual geometric half-dimension so the spring only travels the real pixel delta (e.g. 20dp -> 8dp)
    readonly property real _fullRadius: Math.max(0, Math.min(width, height) / 2)
    readonly property real _resolvedBase: Math.min(root.baseRadius, root._fullRadius)
    readonly property real _resolvedActive: Math.min(root.activeRadius, root._fullRadius)
    readonly property real _resolvedPressed: Math.min(root.pressedRadius, root._fullRadius)

    property real _animatedRadius: {
        if (root.interactive && root.pressed && !root._effectivelyDisabled)
            return root._resolvedPressed;
        if (root.active)
            return root._resolvedActive;
        return root._resolvedBase;
    }

    Behavior on _animatedRadius {
        enabled: root._layoutReady && root.interactive && Theme.motion.enabled
        SpatialSpring { speed: root.morphSpeed }
    }

    radius: Math.max(0, Math.min(root._fullRadius, root._animatedRadius))

    Behavior on color {
        enabled: root._layoutReady
        ColorAnim { speed: "short" }
    }

    Behavior on border.color {
        enabled: root._layoutReady
        ColorAnim { speed: "short" }
    }

    Loader {
        id: stateLayerLoader
        anchors.fill: parent
        z: 1
        active: root.interactive
        sourceComponent: StateLayer {
            radius: root.radius
            stateColor: root.stateColor
            hovered: root.hovered
            focused: root.activeFocus
            pressed: root.pressed
            disabled: root._effectivelyDisabled
        }
    }

    Loader {
        id: mouseLoader
        anchors.fill: parent
        active: root.interactive
        sourceComponent: MouseArea {
            anchors.fill: parent
            enabled: root.interactive && !root._effectivelyDisabled
            hoverEnabled: true
            acceptedButtons: root.acceptRightClick ? (Qt.LeftButton | Qt.RightButton) : Qt.LeftButton
            cursorShape: !root._effectivelyDisabled ? Qt.PointingHandCursor : Qt.ArrowCursor

            onPressed: mouse => {
                if (stateLayerLoader.item)
                    stateLayerLoader.item.triggerRipple(mouse.x, mouse.y);
            }
            onReleased: {
                if (stateLayerLoader.item)
                    stateLayerLoader.item.releaseRipple();
            }
            onCanceled: {
                if (stateLayerLoader.item)
                    stateLayerLoader.item.releaseRipple();
            }
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton)
                    root.rightClicked(mouse);
                else
                    root.clicked(mouse);
            }
            onWheel: wheel => {
                wheel.accepted = root.acceptWheel;
                root.wheelScrolled(wheel);
            }
        }
    }
}
