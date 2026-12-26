import QtQuick
import ".."

// Official Material 3 Switch (m3.material.io/components/switch/specs)
// Reads all track, handle, inset, and state layer tokens from Theme.components.switchSpec
// and animates with Theme-controlled SpatialSpring / EffectsSpring / ColorAnim.
Item {
    id: root

    property bool checked: false
    property string checkedIcon: "check"
    property string uncheckedIcon: ""

    signal toggled(bool newState)

    activeFocusOnTab: root.enabled
    Accessible.role: Accessible.CheckBox
    Accessible.checked: root.checked

    Keys.onReturnPressed: event => {
        if (root.enabled) {
            root.toggled(!root.checked);
            event.accepted = true;
        }
    }
    Keys.onEnterPressed: event => {
        if (root.enabled) {
            root.toggled(!root.checked);
            event.accepted = true;
        }
    }
    Keys.onSpacePressed: event => {
        if (root.enabled) {
            root.toggled(!root.checked);
            event.accepted = true;
        }
    }

    readonly property QtObject _spec: Theme.components.switchSpec

    implicitWidth: root._spec.trackWidth
    implicitHeight: root._spec.trackHeight

    readonly property bool hovered: switchMouse.containsMouse
    readonly property bool pressed: switchMouse.pressed

    Rectangle {
        id: track
        anchors.fill: parent
        radius: root._spec.trackRadius
        color: {
            if (!root.enabled)
                return Theme.withAlpha(
                    root.checked ? Theme.color.onSurface : Theme.color.surfaceContainerHighest,
                    Theme.stateOpacity.disabledContainer
                );
            return root.checked ? Theme.color.primary : Theme.color.surfaceContainerHighest;
        }
        border.width: root.checked ? 0 : root._spec.outlineWidth
        border.color: {
            if (!root.enabled)
                return Theme.withAlpha(Theme.color.onSurface, Theme.stateOpacity.disabledContainer);
            return Theme.color.outline;
        }

        Behavior on color {
            ColorAnim { speed: "short" }
        }

        Behavior on border.color {
            ColorAnim { speed: "short" }
        }

        // 40dp Circular State Layer centered on the thumb
        Rectangle {
            id: thumbStateLayer
            width: root._spec.stateLayerSize
            height: root._spec.stateLayerSize
            radius: height / 2
            anchors.verticalCenter: thumb.verticalCenter
            anchors.horizontalCenter: thumb.horizontalCenter
            color: root.checked ? Theme.color.primary : Theme.color.onSurface
            opacity: {
                if (!root.enabled)
                    return 0.0;
                if (root.pressed)
                    return Theme.stateOpacity.pressed;
                if (root.activeFocus)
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

        // Morphing Thumb Handle
        Rectangle {
            id: thumb
            anchors.verticalCenter: parent.verticalCenter

            readonly property int targetSize: {
                if (root.pressed && root.enabled)
                    return root._spec.thumbPressedSize;
                if (root.checked || root.uncheckedIcon !== "")
                    return root._spec.thumbCheckedSize;
                return root._spec.thumbUncheckedSize;
            }

            width: targetSize
            height: targetSize
            radius: height / 2

            x: {
                if (root.checked)
                    return parent.width - targetSize - (root.pressed ? root._spec.insetPressed : root._spec.insetChecked);
                if (root.pressed)
                    return root._spec.insetPressed;
                return root.uncheckedIcon !== "" ? root._spec.insetChecked : root._spec.insetUnchecked;
            }

            color: {
                if (!root.enabled)
                    return root.checked
                        ? Theme.color.surface
                        : Theme.withAlpha(Theme.color.onSurface, Theme.stateOpacity.disabledContent);
                if (root.checked)
                    return root.pressed ? Theme.color.primaryContainer : Theme.color.onPrimary;
                return root.pressed ? Theme.color.onSurfaceVariant : Theme.color.outline;
            }

            Behavior on x {
                enabled: Theme.motion.enabled
                SpatialSpring { speed: "fast" }
            }

            Behavior on width {
                enabled: Theme.motion.enabled
                SpatialSpring { speed: "fast" }
            }

            Behavior on height {
                enabled: Theme.motion.enabled
                SpatialSpring { speed: "fast" }
            }

            Behavior on color {
                ColorAnim { speed: "short" }
            }

            MaterialSymbol {
                anchors.centerIn: parent
                visible: (root.checked && root.checkedIcon !== "") || (!root.checked && root.uncheckedIcon !== "")
                icon: root.checked ? root.checkedIcon : root.uncheckedIcon
                iconSize: root._spec.iconSize
                weight: 600
                color: {
                    if (!root.enabled)
                        return Theme.withAlpha(Theme.color.onSurface, Theme.stateOpacity.disabledContent);
                    return root.checked ? Theme.color.onPrimaryContainer : Theme.color.surfaceContainerHighest;
                }
            }
        }
    }

    MouseArea {
        id: switchMouse
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.toggled(!root.checked)
    }
}
