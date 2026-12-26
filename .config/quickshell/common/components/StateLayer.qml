import QtQuick
import Quickshell.Widgets
import ".."

// Material 3 State Layer + Radial Ripple (m3.material.io/foundations/interaction/states)
// All durations, opacities, and effects springs are read from Theme.
ClippingRectangle {
    id: root

    property color stateColor: Theme.color.onSurface
    property bool hovered: false
    property bool pressed: false
    property bool focused: false
    property bool disabled: false

    property real pressX: width / 2
    property real pressY: height / 2

    anchors.fill: parent
    color: "transparent"
    radius: parent ? (parent.radius !== undefined ? parent.radius : 0) : 0

    readonly property real maxRippleRadius: Math.hypot(root.width, root.height) * Theme.components.ripple.coverMultiplier

    function triggerRipple(x, y) {
        if (root.disabled || !Theme.motion.enabled)
            return;
        root.pressX = x;
        root.pressY = y;
        rippleFadeOut.stop();
        rippleCircle.diameter = Math.min(
            Theme.components.ripple.maxInitialDiameter,
            Math.min(root.width, root.height) * Theme.components.ripple.initialRatio
        );
        rippleCircle.opacity = Theme.stateOpacity.pressed;
        rippleExpand.restart();
    }

    function releaseRipple() {
        rippleFadeOut.restart();
    }

    onDisabledChanged: {
        if (root.disabled) {
            rippleExpand.stop();
            rippleFadeOut.stop();
            rippleCircle.opacity = 0.0;
        }
    }

    // 1. Hover / Focus / Press State Layer Tint
    Rectangle {
        id: hoverTint
        anchors.fill: parent
        color: root.stateColor
        opacity: {
            if (root.disabled)
                return 0.0;
            if (root.pressed && !Theme.motion.enabled)
                return Theme.stateOpacity.pressed;
            if (root.focused)
                return Theme.stateOpacity.focus;
            if (root.hovered)
                return Theme.stateOpacity.hover;
            return 0.0;
        }

        Behavior on opacity {
            enabled: Theme.motion.enabled
            EffectsSpring { speed: "fast" }
        }
    }

    // 2. Radial M3 Ripple originating from pointer press coordinates
    Rectangle {
        id: rippleCircle
        property real diameter: 0
        width: diameter
        height: diameter
        radius: diameter / 2
        x: root.pressX - diameter / 2
        y: root.pressY - diameter / 2
        color: root.stateColor
        opacity: 0.0
        visible: opacity > 0.005

        NumberAnimation {
            id: rippleExpand
            target: rippleCircle
            property: "diameter"
            to: root.maxRippleRadius * 2
            duration: Theme.components.ripple.expandDuration
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            id: rippleFadeOut
            target: rippleCircle
            property: "opacity"
            to: 0.0
            duration: Theme.components.ripple.fadeOutDuration
            easing.type: Easing.OutQuad
            onStopped: rippleExpand.stop()
        }
    }
}
