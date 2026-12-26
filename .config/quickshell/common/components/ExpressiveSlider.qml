import QtQuick
import ".."

// Official Material 3 Expressive Slider (m3.material.io/components/sliders/specs)
// Reads all track, handle, gap, and stop indicator tokens from Theme.components.slider
// and animates with Theme-controlled SpatialSpring / ColorAnim.
Item {
    id: root

    property real value: 0.5          // Current value in [from, to]
    property real from: 0.0
    property real to: 1.0
    property real stepSize: 0.0       // 0 = automatic 5% step for keyboard/wheel
    property bool live: true
    property bool acceptWheel: true
    property bool wavy: false
    property bool playing: false

    readonly property real _step: root.stepSize > 0
        ? root.stepSize
        : (root.to > root.from ? (root.to - root.from) * 0.05 : 0.05)

    property real _dragValue: root.value

    activeFocusOnTab: root.enabled
    Accessible.role: Accessible.Slider

    Keys.onLeftPressed: event => {
        if (!root.enabled || root.to <= root.from)
            return;
        root.moved(Math.max(root.from, Math.min(root.to, root.value - root._step)));
        event.accepted = true;
    }
    Keys.onRightPressed: event => {
        if (!root.enabled || root.to <= root.from)
            return;
        root.moved(Math.max(root.from, Math.min(root.to, root.value + root._step)));
        event.accepted = true;
    }

    property real _wavePhase: 0.0
    property real _waveAmp: (root.wavy && root.playing) ? 1.0 : 0.0

    Behavior on _waveAmp {
        NumberAnimation {
            duration: Theme.motion.enabled ? 220 : 0
            easing.type: Easing.OutCubic
        }
    }

    NumberAnimation on _wavePhase {
        from: 0
        to: Math.PI * 2
        duration: 1600
        loops: Animation.Infinite
        running: root.wavy && root.playing && wavyTrackCanvas.visible && Theme.motion.enabled
    }

    property int trackHeight: Theme.components.slider.trackHeight
    property int handleHeight: Theme.components.slider.handleHeight
    property color activeTrackColor: Theme.color.primary
    property color inactiveTrackColor: Theme.color.secondaryContainer
    property color thumbColor: Theme.color.primary
    property color stopIndicatorColor: Theme.color.onSecondaryContainer

    signal moved(real newValue)

    readonly property real _displayValue: (dragArea.pressed && !root.live) ? root._dragValue : root.value
    readonly property real normalizedValue: {
        if (root.to <= root.from)
            return 0.0;
        return Math.max(0.0, Math.min(1.0, (root._displayValue - root.from) / (root.to - root.from)));
    }

    readonly property bool pressed: dragArea.pressed
    readonly property bool hovered: dragArea.containsMouse

    implicitWidth: 200
    implicitHeight: root.handleHeight

    on_WavePhaseChanged: wavyTrackCanvas._repaint()
    on_WaveAmpChanged: wavyTrackCanvas._repaint()
    onActiveTrackColorChanged: wavyTrackCanvas._repaint()
    onEnabledChanged: wavyTrackCanvas._repaint()
    onTrackHeightChanged: wavyTrackCanvas._repaint()

    Connections {
        target: Theme
        function onModeChanged() {
            wavyTrackCanvas._repaint();
        }
    }

    Item {
        id: trackContainer
        anchors.fill: parent

        readonly property int thumbGap: Theme.components.slider.thumbTrackGap
        readonly property int thumbWidth: root.pressed
            ? Theme.components.slider.handleWidthPressed
            : Theme.components.slider.handleWidthIdle
        readonly property real outerRadius: root.trackHeight / 2
        readonly property real innerRadius: Theme.components.slider.insideCornerRadius
        readonly property real thumbCenterX: Math.max(
            thumbWidth / 2,
            Math.min(width - thumbWidth / 2, root.normalizedValue * width)
        )

        // 1. Active (Left) Track
        Rectangle {
            id: activeTrack
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            height: root.trackHeight
            width: Math.max(0, trackContainer.thumbCenterX - (trackContainer.thumbWidth / 2) - trackContainer.thumbGap)
            visible: !root.wavy && width > 0

            topLeftRadius: trackContainer.outerRadius
            bottomLeftRadius: trackContainer.outerRadius
            topRightRadius: trackContainer.innerRadius
            bottomRightRadius: trackContainer.innerRadius

            color: root.enabled
                ? root.activeTrackColor
                : Theme.withAlpha(Theme.color.onSurface, Theme.stateOpacity.disabledContent)

            Behavior on color {
                ColorAnim { speed: "short" }
            }
        }

        // 1b. Material 3 Expressive Wavy Active Track
        Canvas {
            id: wavyTrackCanvas
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: activeTrack.width
            height: Math.max(root.trackHeight, 12)
            visible: root.wavy && width > 2
            antialiasing: true

            function _repaint() {
                if (root.wavy && visible && width > 2 && height > 0)
                    requestPaint();
            }

            onWidthChanged: _repaint()
            onHeightChanged: _repaint()
            onVisibleChanged: _repaint()

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const w = width;
                const h = height;
                if (w <= 2 || h <= 0)
                    return;

                const strokeW = Math.max(3, Math.min(5, root.trackHeight));
                const pad = strokeW / 2;
                const usableW = Math.max(1, w - strokeW);
                const midY = h / 2;
                const amp = Math.max(0, (h - strokeW - 2) / 2) * root._waveAmp;
                const wavelength = 22.0;
                const steps = Math.max(12, Math.round(usableW / 2));

                ctx.beginPath();
                for (let i = 0; i <= steps; ++i) {
                    const t = i / steps;
                    const x = pad + t * usableW;
                    const y = midY + Math.sin((x / wavelength) * Math.PI * 2 - root._wavePhase) * amp;
                    if (i === 0)
                        ctx.moveTo(x, y);
                    else
                        ctx.lineTo(x, y);
                }
                ctx.strokeStyle = root.enabled
                    ? root.activeTrackColor
                    : Theme.withAlpha(Theme.color.onSurface, Theme.stateOpacity.disabledContent);
                ctx.lineWidth = strokeW;
                ctx.lineCap = "round";
                ctx.lineJoin = "round";
                ctx.stroke();
            }
        }

        // 2. Inactive (Right) Track
        Rectangle {
            id: inactiveTrack
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: root.trackHeight
            width: Math.max(0, parent.width - trackContainer.thumbCenterX - (trackContainer.thumbWidth / 2) - trackContainer.thumbGap)
            visible: width > 0

            topLeftRadius: trackContainer.innerRadius
            bottomLeftRadius: trackContainer.innerRadius
            topRightRadius: trackContainer.outerRadius
            bottomRightRadius: trackContainer.outerRadius

            color: root.enabled
                ? root.inactiveTrackColor
                : Theme.withAlpha(Theme.color.onSurface, Theme.stateOpacity.disabledContainer)

            Behavior on color {
                ColorAnim { speed: "short" }
            }

            // Stop Indicator
            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: Theme.components.slider.stopIndicatorInset
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.components.slider.stopIndicatorSize
                height: Theme.components.slider.stopIndicatorSize
                radius: width / 2
                visible: parent.width > 12
                color: root.enabled
                    ? root.stopIndicatorColor
                    : Theme.withAlpha(Theme.color.onSurface, Theme.stateOpacity.disabledContent)
            }
        }

        // 3. Vertical Capsule Handle + Hover/Focus State Halo
        Rectangle {
            id: thumbHalo
            anchors.centerIn: thumb
            width: thumb.width + 12
            height: thumb.height + 6
            radius: width / 2
            color: root.thumbColor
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

        Rectangle {
            id: thumb
            x: trackContainer.thumbCenterX - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: trackContainer.thumbWidth
            height: root.handleHeight
            radius: width / 2
            color: root.enabled
                ? root.thumbColor
                : Theme.withAlpha(Theme.color.onSurface, Theme.stateOpacity.disabledContent)

            Behavior on width {
                enabled: Theme.motion.enabled
                SpatialSpring { speed: "fast" }
            }
        }
    }

    MouseArea {
        id: dragArea
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

        function mapMouseX(mouseX) {
            if (width <= 0 || root.to <= root.from)
                return root.value;
            const clampedRatio = Math.max(0.0, Math.min(1.0, mouseX / width));
            return root.from + clampedRatio * (root.to - root.from);
        }

        onPressed: mouse => {
            root.forceActiveFocus();
            const mapped = mapMouseX(mouse.x);
            root._dragValue = mapped;
            if (root.live)
                root.moved(mapped);
        }
        onPositionChanged: mouse => {
            if (!pressed)
                return;
            const mapped = mapMouseX(mouse.x);
            root._dragValue = mapped;
            if (root.live)
                root.moved(mapped);
        }
        onReleased: mouse => {
            const mapped = mapMouseX(mouse.x);
            root._dragValue = mapped;
            if (!root.live)
                root.moved(mapped);
        }
        onWheel: wheel => {
            if (!root.acceptWheel || !root.enabled || root.to <= root.from || wheel.angleDelta.y === 0) {
                wheel.accepted = false;
                return;
            }
            const delta = wheel.angleDelta.y > 0 ? root._step : -root._step;
            const next = Math.max(root.from, Math.min(root.to, root.value + delta));
            root.moved(next);
            wheel.accepted = true;
        }
    }
}
