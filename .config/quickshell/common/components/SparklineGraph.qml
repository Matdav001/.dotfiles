import QtQuick
import ".."

Item {
    id: root

    property var values: []
    property color lineColor: Theme.color.primary
    property real maxValue: 100
    property int maxPoints: 30

    implicitHeight: 54
    implicitWidth: 200

    readonly property color gridColor: Theme.color.outlineVariant

    function _repaint() {
        if (root.visible && width > 0 && height > 0)
            canvas.requestPaint();
    }

    onValuesChanged: _repaint()
    onLineColorChanged: _repaint()
    onMaxValueChanged: _repaint()
    onMaxPointsChanged: _repaint()
    onGridColorChanged: _repaint()
    onWidthChanged: _repaint()
    onHeightChanged: _repaint()
    onVisibleChanged: _repaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        antialiasing: true

        onPaint: {
            const ctx = getContext("2d");
            const w = width;
            const h = height;
            ctx.clearRect(0, 0, w, h);

            if (w <= 0 || h <= 0)
                return;

            // Subtle horizontal reference grid lines (25%, 50%, 75%)
            ctx.strokeStyle = Theme.withAlpha(root.gridColor, 0.25);
            ctx.lineWidth = 1;
            for (let g = 1; g <= 3; ++g) {
                const gy = Math.round(h * (g / 4)) + 0.5;
                ctx.beginPath();
                ctx.moveTo(0, gy);
                ctx.lineTo(w, gy);
                ctx.stroke();
            }

            if (!Array.isArray(root.values) || root.values.length === 0)
                return;

            const slots = Math.max(2, root.maxPoints);
            const pts = root.values.length > slots
                ? root.values.slice(root.values.length - slots)
                : root.values;

            const padY = 4;
            const padRight = 3;
            const usableW = Math.max(1, w - padRight);
            const usableH = Math.max(4, h - padY * 2);
            const stepX = usableW / (slots - 1);
            const startX = usableW - (pts.length - 1) * stepX;

            function ptX(i) {
                return startX + i * stepX;
            }
            function ptY(v) {
                const num = Number(v);
                const safe = Number.isFinite(num) ? num : 0;
                const denom = root.maxValue > 0 ? root.maxValue : 1;
                const ratio = Math.max(0, Math.min(1, safe / denom));
                return h - padY - ratio * usableH;
            }

            // Build smooth path
            ctx.beginPath();
            if (pts.length === 1) {
                const y0 = ptY(pts[0]);
                ctx.moveTo(0, y0);
                ctx.lineTo(usableW, y0);
            } else {
                ctx.moveTo(ptX(0), ptY(pts[0]));
                for (let i = 1; i < pts.length; ++i) {
                    const x0 = ptX(i - 1);
                    const y0 = ptY(pts[i - 1]);
                    const x1 = ptX(i);
                    const y1 = ptY(pts[i]);
                    const cx = (x0 + x1) * 0.5;
                    ctx.bezierCurveTo(cx, y0, cx, y1, x1, y1);
                }
            }

            // Stroke line
            ctx.strokeStyle = root.lineColor;
            ctx.lineWidth = 2;
            ctx.lineCap = "round";
            ctx.lineJoin = "round";
            ctx.stroke();

            // Area gradient fill underneath
            if (pts.length >= 2) {
                ctx.lineTo(ptX(pts.length - 1), h);
                ctx.lineTo(ptX(0), h);
                ctx.closePath();

                const grad = ctx.createLinearGradient(0, 0, 0, h);
                grad.addColorStop(0, Theme.withAlpha(root.lineColor, 0.28));
                grad.addColorStop(1, Theme.withAlpha(root.lineColor, 0.0));
                ctx.fillStyle = grad;
                ctx.fill();
            }

            // Latest point indicator dot
            const lastX = pts.length === 1 ? usableW : ptX(pts.length - 1);
            const lastY = ptY(pts[pts.length - 1]);
            ctx.beginPath();
            ctx.arc(lastX, lastY, 3, 0, Math.PI * 2);
            ctx.fillStyle = root.lineColor;
            ctx.fill();
        }
    }
}
