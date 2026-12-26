pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "../common"

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    // Track default sink and source so their audio properties remain bound and reactive
    PwObjectTracker {
        objects: [root.sink, root.source]
    }

    readonly property bool ready: Pipewire.ready && root.sink !== null && root.sink.ready && root.sink.audio !== null
    readonly property real volume: {
        const v = (root.sink && root.sink.ready && root.sink.audio) ? root.sink.audio.volume : 0.0;
        return Number.isFinite(v) ? Math.max(0.0, Math.min(1.0, v)) : 0.0;
    }
    readonly property bool muted: (root.sink && root.sink.ready && root.sink.audio) ? root.sink.audio.muted : false
    readonly property int percentage: Math.round(root.volume * 100)
    readonly property string sinkDescription: (root.sink && root.sink.description) ? root.sink.description : "Audio Output"

    readonly property real micVolume: {
        const v = (root.source && root.source.ready && root.source.audio) ? root.source.audio.volume : 0.0;
        return Number.isFinite(v) ? Math.max(0.0, Math.min(1.0, v)) : 0.0;
    }
    readonly property bool micMuted: (root.source && root.source.ready && root.source.audio) ? root.source.audio.muted : false

    function _iconForState(pct, isMuted) {
        if (isMuted || pct <= 0)
            return "volume_off";
        if (pct < 33)
            return "volume_mute";
        if (pct < 66)
            return "volume_down";
        return "volume_up";
    }

    readonly property string volumeIcon: root._iconForState(root.percentage, root.muted)
    readonly property string micIcon: root.micMuted ? "mic_off" : "mic"

    function setVolume(newVolume, triggerOsd = true) {
        if (!root.sink || !root.sink.ready || !root.sink.audio || !Number.isFinite(newVolume))
            return;
        const clamped = Math.round(Math.max(0.0, Math.min(1.0, newVolume)) * 100) / 100;
        const nextMuted = clamped > 0 ? false : root.sink.audio.muted;
        const nextPct = Math.round(clamped * 100);
        if (root.sink.audio.muted && clamped > 0)
            root.sink.audio.muted = false;
        root.sink.audio.volume = clamped;
        if (triggerOsd) {
            ShellState.showOsd(
                "volume",
                clamped,
                root._iconForState(nextPct, nextMuted),
                nextMuted ? "Muted" : (nextPct + "%"),
                nextMuted
            );
        }
    }

    function setMicVolume(newVolume) {
        if (!root.source || !root.source.ready || !root.source.audio || !Number.isFinite(newVolume))
            return;
        const clamped = Math.round(Math.max(0.0, Math.min(1.0, newVolume)) * 100) / 100;
        if (root.source.audio.muted && clamped > 0)
            root.source.audio.muted = false;
        root.source.audio.volume = clamped;
    }

    function adjustVolume(delta, triggerOsd = true) {
        if (!Number.isFinite(delta))
            return;
        const snapped = Math.round((root.volume + delta) * 20) / 20;
        setVolume(snapped, triggerOsd);
    }

    function toggleMute(triggerOsd = true) {
        if (!root.sink || !root.sink.ready || !root.sink.audio)
            return;
        const nextMuted = !root.sink.audio.muted;
        const curVol = root.volume;
        const curPct = Math.round(curVol * 100);
        root.sink.audio.muted = nextMuted;
        if (triggerOsd) {
            ShellState.showOsd(
                "volume",
                nextMuted ? 0.0 : curVol,
                root._iconForState(curPct, nextMuted),
                nextMuted ? "Muted" : (curPct + "%"),
                nextMuted
            );
        }
    }

    function toggleMicMute() {
        if (!root.source || !root.source.ready || !root.source.audio)
            return;
        root.source.audio.muted = !root.source.audio.muted;
    }

    // Live audio energy (0.0..1.0) via native PipeWire peak monitor (zero subprocesses)
    readonly property bool anyMediaPlaying: {
        const list = ShellState.mediaPlayers;
        for (let i = 0; i < list.length; ++i) {
            if (list[i] && list[i].isPlaying)
                return true;
        }
        return false;
    }

    readonly property bool visualizerNeeded:
        root.anyMediaPlaying
        && !root.muted
        && Theme.motion.enabled
        && (ConfigService.moduleSection("media") !== ""
            || ShellState.controlCenterOpen
            || ShellState.activeBarMenu === "media")

    property real audioLevel: 0.0

    onVisualizerNeededChanged: {
        if (!visualizerNeeded)
            root.audioLevel = 0.0;
    }

    PwNodePeakMonitor {
        id: peakMonitor
        node: root.sink
        enabled: root.visualizerNeeded

        onPeakChanged: {
            if (!root.visualizerNeeded) {
                root.audioLevel = 0.0;
                return;
            }
            const raw = Number.isFinite(peak) ? Math.max(0.0, Math.min(1.0, peak)) : 0.0;
            const shaped = Math.pow(raw, 0.75);
            const alpha = shaped > root.audioLevel ? 0.55 : 0.2;
            root.audioLevel = Math.max(0.0, Math.min(1.0, root.audioLevel * (1.0 - alpha) + shaped * alpha));
        }
    }
}
