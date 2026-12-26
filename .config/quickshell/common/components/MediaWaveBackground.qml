import QtQuick
import QtQuick.Effects
import ".."

// Blurred album art + single smooth music-reactive wave background
Item {
    id: root

    property string artUrl: ""
    property bool playing: false
    property real audioLevel: 0.0
    property real cornerRadius: Theme.shape.extraLarge
    property bool active: true
    property real waveCycles: 2.0
    property real amplitudeScale: 1.0
    property color waveColor: Theme.color.primary

    readonly property bool _animate: root.visible && root.playing && root.active && Theme.motion.enabled
    readonly property bool _hasArt: artSource.status === Image.Ready
    readonly property bool renderActive: root.visible && root.active

    property real smoothLevel: (root.renderActive && root.playing) ? root.audioLevel : 0.0
    property real wavePhase: 0.0
    property real waveEnergy: (root.renderActive && root.playing) ? 1.0 : 0.0

    function _repaint() {
        if (root.renderActive && width > 0 && height > 0)
            waveCanvas.requestPaint();
    }

    Behavior on smoothLevel {
        NumberAnimation {
            duration: Theme.motion.enabled ? 85 : 0
            easing.type: Easing.OutCubic
        }
    }

    Behavior on waveEnergy {
        NumberAnimation {
            duration: Theme.motion.enabled ? 300 : 0
            easing.type: Easing.OutCubic
        }
    }

    NumberAnimation on wavePhase {
        from: 0
        to: Math.PI * 2
        duration: 6500
        loops: Animation.Infinite
        running: root._animate
    }

    onSmoothLevelChanged: _repaint()
    onWavePhaseChanged: _repaint()
    onWaveEnergyChanged: _repaint()
    onWaveColorChanged: _repaint()
    onWaveCyclesChanged: _repaint()
    onAmplitudeScaleChanged: _repaint()
    onWidthChanged: _repaint()
    onHeightChanged: _repaint()
    onRenderActiveChanged: _repaint()

    Rectangle {
        id: bgMask
        anchors.fill: parent
        radius: root.cornerRadius
        color: "#ffffff"
        visible: false
        layer.enabled: true
    }

    Item {
        id: artContainer
        anchors.fill: parent
        clip: true
        visible: false
        layer.enabled: true

        Image {
            id: artSource
            anchors.fill: parent
            source: root.artUrl
            sourceSize: Qt.size(256, 256)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            scale: (root._animate && root._hasArt) ? 1.14 : 1.06

            Behavior on scale {
                enabled: Theme.motion.enabled && root._hasArt
                NumberAnimation {
                    duration: Theme.motion.enabled ? 4000 : 0
                    easing.type: Easing.InOutSine
                }
            }
        }
    }

    Item {
        id: bgContent
        anchors.fill: parent
        visible: false
        layer.enabled: true

        // Blurred album art backdrop
        MultiEffect {
            anchors.fill: parent
            source: artContainer
            visible: root._hasArt
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 0.85
            blurMax: 44
            saturation: 0.20
            opacity: root._hasArt ? (root.playing ? 0.50 : 0.34) : 0.0

            Behavior on opacity {
                enabled: Theme.motion.enabled
                EffectsSpring { speed: "default" }
            }
        }

        // Subtle readability scrim over album art
        Rectangle {
            anchors.fill: parent
            color: Theme.withAlpha(Theme.color.surfaceContainer, root._hasArt ? 0.55 : 0.0)
        }

        // Single smooth filled wave (no top stroke line)
        Canvas {
            id: waveCanvas
            anchors.fill: parent
            antialiasing: true

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const w = width;
                const h = height;
                if (w <= 0 || h <= 0)
                    return;

                const energy = root.waveEnergy;
                if (energy <= 0.005)
                    return;

                const level = root.smoothLevel;
                const baseY = h * 0.58;
                const amp = h * (0.05 + level * 0.34) * root.amplitudeScale * energy;
                const steps = 40;
                const pts = [];

                for (let i = 0; i <= steps; ++i) {
                    const t = i / steps;
                    const x = t * w;
                    const y = baseY - Math.sin(t * Math.PI * 2 * root.waveCycles - root.wavePhase) * amp;
                    pts.push({ x: x, y: y });
                }

                ctx.beginPath();
                ctx.moveTo(0, h);
                ctx.lineTo(pts[0].x, pts[0].y);
                for (let i = 1; i < pts.length - 1; ++i) {
                    const xc = (pts[i].x + pts[i + 1].x) * 0.5;
                    const yc = (pts[i].y + pts[i + 1].y) * 0.5;
                    ctx.quadraticCurveTo(pts[i].x, pts[i].y, xc, yc);
                }
                const last = pts[pts.length - 1];
                ctx.lineTo(last.x, last.y);
                ctx.lineTo(w, h);
                ctx.closePath();

                const grad = ctx.createLinearGradient(0, Math.max(0, baseY - amp), 0, h);
                grad.addColorStop(0.0, Theme.withAlpha(root.waveColor, (0.20 + level * 0.24) * energy));
                grad.addColorStop(1.0, Theme.withAlpha(root.waveColor, 0.04 * energy));
                ctx.fillStyle = grad;
                ctx.fill();
            }
        }
    }

    MultiEffect {
        anchors.fill: parent
        source: bgContent
        visible: root._hasArt || root.waveEnergy > 0.005
        maskEnabled: true
        maskSource: bgMask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }
}
