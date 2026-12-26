import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Effects

/**
 * Smoothed audio-spectrum waveform Canvas driven by `points` (cava frames).
 * Throttles repaints to ~30 fps and optionally applies a soft MultiEffect blur.
 */
Canvas {
    id: root

    // =========================================================================
    // Configuration & Style Properties
    // =========================================================================
    property list<var> points
    property real maxVisualizerValue: 1000
    property int smoothing: 2
    property bool live: true
    property color color: Appearance.m3colors.m3primary
    property real fillOpacity: 0.15
    property real strokeOpacity: 0
    property bool enableBlur: true

    property bool paintPending: false

    anchors.fill: parent

    // =========================================================================
    // Frame Coalescing (~30 fps cap to prevent unbounded blur-layer churn)
    // =========================================================================
    onPointsChanged: {
        if (!paintThrottle.running) {
            paintThrottle.start();
            root.requestPaint();
        } else {
            root.paintPending = true;
        }
    }

    Timer {
        id: paintThrottle
        interval: 33
        onTriggered: {
            if (root.paintPending) {
                root.paintPending = false;
                root.requestPaint();
                paintThrottle.start();
            }
        }
    }

    // =========================================================================
    // Waveform Rendering
    // =========================================================================
    onPaint: {
        var ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);

        var points = root.points;
        var maxVal = root.maxVisualizerValue || 1;
        var h = height;
        var w = width;
        var n = points.length;
        if (n < 2) return;

        // Moving-average smoothing in a local JS array (avoids QML property change overhead)
        var smoothWindow = root.smoothing;
        var smoothPoints = [];
        for (var i = 0; i < n; ++i) {
            var sum = 0;
            var count = 0;
            for (var j = -smoothWindow; j <= smoothWindow; ++j) {
                var idx = Math.max(0, Math.min(n - 1, i + j));
                sum += points[idx];
                count++;
            }
            smoothPoints.push(sum / count);
        }
        if (!root.live) smoothPoints.fill(0);

        // Filled wave body
        ctx.beginPath();
        ctx.moveTo(0, h);
        for (var i = 0; i < n; ++i) {
            var x = i * w / (n - 1);
            var y = h - (smoothPoints[i] / maxVal) * h;
            ctx.lineTo(x, y);
        }
        ctx.lineTo(w, h);
        ctx.closePath();

        ctx.fillStyle = Qt.rgba(root.color.r, root.color.g, root.color.b, root.fillOpacity);
        ctx.fill();

        // Optional crisp top contour stroke (used in compact widgets like Dynamic Island)
        if (root.strokeOpacity > 0) {
            ctx.beginPath();
            for (var i = 0; i < n; ++i) {
                var sx = i * w / (n - 1);
                var sy = h - (smoothPoints[i] / maxVal) * h;
                if (i === 0) ctx.moveTo(sx, sy);
                else ctx.lineTo(sx, sy);
            }
            ctx.strokeStyle = Qt.rgba(root.color.r, root.color.g, root.color.b, root.strokeOpacity);
            ctx.lineWidth = 1.5;
            ctx.stroke();
        }
    }

    layer.enabled: root.enableBlur
    layer.effect: MultiEffect {
        source: root
        saturation: 0.2
        blurEnabled: true
        blurMax: 7
        blur: 1
    }
}
