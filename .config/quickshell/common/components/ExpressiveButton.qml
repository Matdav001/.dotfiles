import QtQuick
import QtQuick.Layouts
import ".."

// Official Material 3 Expressive Button (https://m3.material.io/components/buttons/specs)
// Reads all size, padding, gap, and A/B/C corner radius tokens from Theme.components.button
// and animates with Theme-controlled SpatialSpring.
ExpressiveSurface {
    id: root

    // Color styles: "filled" | "tonal" | "elevated" | "outlined" | "text"
    property string variant: "tonal"
    // Size tiers: "xs" (32dp) | "s" (40dp) | "m" (56dp) | "l" (96dp) | "xl" (136dp)
    property string sizeSpec: "s"
    // Resting shape family: "round" (A) | "square" (B)
    property string shapeMode: "round"

    property string text: ""
    property string icon: ""

    readonly property QtObject _spec: Theme.components.buttonSpec(root.sizeSpec)

    property int iconSize: root._spec.iconSize
    property int horizontalPadding: root.text === "" ? Theme.components.button.iconOnlyPaddingH : root._spec.paddingH
    property int verticalPadding: 0

    interactive: true
    Accessible.role: Accessible.Button
    Accessible.name: root.text !== "" ? root.text : root.icon
    implicitHeight: Math.max(root._spec.height, contentRow.implicitHeight + verticalPadding * 2)
    implicitWidth: contentRow.implicitWidth + horizontalPadding * 2

    // A (Round = Full) <-> B (Square = 12/16/28dp) <-> C (Pressed = 8/12/16dp)
    baseRadius: root.shapeMode === "square" ? root._spec.squareRadius : Theme.shape.full
    activeRadius: root.shapeMode === "square" ? Theme.shape.full : root._spec.squareRadius
    pressedRadius: root._spec.pressedRadius

    surfaceColor: {
        if (root._effectivelyDisabled) {
            return (root.variant === "outlined" || root.variant === "text")
                ? "transparent"
                : Theme.withAlpha(Theme.color.onSurface, Theme.stateOpacity.disabledContainer);
        }
        if (root.active)
            return Theme.color.primary;
        switch (root.variant) {
        case "filled":
            return Theme.color.primary;
        case "tonal":
            return Theme.color.secondaryContainer;
        case "elevated":
            return Theme.color.surfaceContainerLow;
        case "outlined":
        case "text":
            return "transparent";
        default:
            return Theme.color.secondaryContainer;
        }
    }

    readonly property color contentColor: {
        if (root._effectivelyDisabled)
            return Theme.withAlpha(Theme.color.onSurface, Theme.stateOpacity.disabledContent);
        if (root.active)
            return Theme.color.onPrimary;
        switch (root.variant) {
        case "filled":
            return Theme.color.onPrimary;
        case "tonal":
            return Theme.color.onSecondaryContainer;
        case "elevated":
        case "text":
            return Theme.color.primary;
        case "outlined":
            return Theme.color.onSurfaceVariant;
        default:
            return Theme.color.onSecondaryContainer;
        }
    }

    readonly property QtObject _textStyle: {
        switch (root.sizeSpec) {
        case "m":  return Theme.typography.titleMedium;
        case "l":  return Theme.typography.headlineSmall;
        case "xl": return Theme.typography.headlineLarge;
        default:   return Theme.typography.labelLarge;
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

    Behavior on implicitWidth {
        enabled: root.layoutReady && Theme.motion.enabled
        SpatialSpring { speed: "fast" }
    }

    RowLayout {
        id: contentRow
        anchors.centerIn: parent
        width: Math.min(implicitWidth, Math.max(0, parent.width - root.horizontalPadding * 2))
        spacing: root._spec.gap

        MaterialSymbol {
            Layout.alignment: Qt.AlignVCenter
            visible: root.icon !== ""
            icon: root.icon
            iconSize: root.iconSize
            fill: root.active ? 1.0 : 0.0
            weight: root.active ? 600 : 400
            color: root.contentColor
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: true
            visible: root.text !== ""
            text: root.text
            color: root.contentColor
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font.family: root._textStyle.family
            font.pixelSize: root._textStyle.size
            font.weight: root._textStyle.weight
            font.letterSpacing: root._textStyle.letterSpacing
        }
    }
}
