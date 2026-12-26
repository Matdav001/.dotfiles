import QtQuick
import ".."

// Official Material 3 Expressive Icon Button (https://m3.material.io/components/icon-buttons/specs)
// Reads all size and A/B/C corner radius tokens from Theme.components.button
// and animates with Theme-controlled SpatialSpring.
ExpressiveSurface {
    id: root

    // Color styles: "standard" | "filled" | "tonal" | "outlined"
    property string variant: "tonal"
    // Size tiers: "xs" (32dp) | "s" (40dp) | "m" (56dp) | "l" (96dp) | "xl" (136dp)
    property string sizeSpec: "s"
    // Resting shape family: "round" (A) | "square" (B)
    property string shapeMode: "round"

    readonly property QtObject _spec: Theme.components.buttonSpec(root.sizeSpec)

    property string icon: ""
    property int size: root._spec.height
    property int iconSize: root.size === root._spec.height
        ? root._spec.iconSize
        : (root.size >= 136 ? 40 : (root.size >= 96 ? 32 : (root.size >= 56 ? 24 : 18)))
    property color containerColorOverride: "transparent"
    property color contentColorOverride: "transparent"

    readonly property real _squareRadius: Theme.components.iconButtonSquareRadius(root.size)
    readonly property real _pressedSpecRadius: Theme.components.iconButtonPressedRadius(root.size)

    interactive: true
    Accessible.role: Accessible.Button
    Accessible.name: root.icon
    implicitWidth: root.size
    implicitHeight: root.size

    // A (Round = Full) <-> B (Square = 12/16/28dp) <-> C (Pressed = 8/12/16dp)
    baseRadius: root.shapeMode === "square" ? root._squareRadius : Theme.shape.full
    activeRadius: root.shapeMode === "square" ? Theme.shape.full : root._squareRadius
    pressedRadius: root._pressedSpecRadius

    surfaceColor: {
        if (root._effectivelyDisabled)
            return root.variant === "standard" || root.variant === "outlined"
                ? "transparent"
                : Theme.withAlpha(Theme.color.onSurface, Theme.stateOpacity.disabledContainer);
        if (root.containerColorOverride.a > 0)
            return root.containerColorOverride;
        if (root.active) {
            switch (root.variant) {
            case "filled":
                return Theme.color.primary;
            case "tonal":
                return Theme.color.secondaryContainer;
            case "outlined":
                return Theme.color.inverseSurface;
            case "standard":
                return "transparent";
            default:
                return Theme.color.primary;
            }
        }
        switch (root.variant) {
        case "filled":
            return Theme.color.surfaceContainerHighest;
        case "tonal":
            return Theme.color.surfaceContainerHigh;
        case "outlined":
        case "standard":
            return "transparent";
        default:
            return Theme.color.surfaceContainerHigh;
        }
    }

    readonly property color contentColor: {
        if (root._effectivelyDisabled)
            return Theme.withAlpha(Theme.color.onSurface, Theme.stateOpacity.disabledContent);
        if (root.contentColorOverride.a > 0)
            return root.contentColorOverride;
        if (root.active) {
            switch (root.variant) {
            case "filled":
                return Theme.color.onPrimary;
            case "tonal":
                return Theme.color.onSecondaryContainer;
            case "outlined":
                return Theme.color.inverseOnSurface;
            case "standard":
                return Theme.color.primary;
            default:
                return Theme.color.onPrimary;
            }
        }
        switch (root.variant) {
        case "filled":
            return Theme.color.primary;
        case "tonal":
        case "outlined":
        case "standard":
        default:
            return Theme.color.onSurfaceVariant;
        }
    }

    stateColor: root.contentColor
    outlineColor: {
        if (root.variant !== "outlined" || root.active)
            return "transparent";
        return root._effectivelyDisabled
            ? Theme.withAlpha(Theme.color.onSurface, Theme.stateOpacity.disabledContainer)
            : Theme.color.outlineVariant;
    }
    outlineWidth: (root.variant === "outlined" && !root.active) ? 1 : 0

    MaterialSymbol {
        anchors.centerIn: parent
        icon: root.icon
        iconSize: root.iconSize
        fill: root.active ? 1.0 : 0.0
        weight: root.active ? 600 : 400
        color: root.contentColor
    }
}
