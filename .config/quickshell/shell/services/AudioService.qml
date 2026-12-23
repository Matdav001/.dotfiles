pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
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

    readonly property bool ready: Pipewire.ready && root.sink !== null && root.sink.audio !== null
    readonly property real volume: (root.sink && root.sink.audio) ? Math.max(0.0, Math.min(1.0, root.sink.audio.volume)) : 0.0
    readonly property bool muted: (root.sink && root.sink.audio) ? root.sink.audio.muted : false
    readonly property int percentage: Math.round(root.volume * 100)
    readonly property string sinkDescription: (root.sink && root.sink.description) ? root.sink.description : "Audio Output"

    readonly property real micVolume: (root.source && root.source.audio) ? Math.max(0.0, Math.min(1.0, root.source.audio.volume)) : 0.0
    readonly property bool micMuted: (root.source && root.source.audio) ? root.source.audio.muted : false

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
        if (!root.sink || !root.sink.audio)
            return;
        const clamped = Math.round(Math.max(0.0, Math.min(1.0, newVolume)) * 20) / 20;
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
        if (!root.source || !root.source.audio)
            return;
        const clamped = Math.round(Math.max(0.0, Math.min(1.0, newVolume)) * 20) / 20;
        if (root.source.audio.muted && clamped > 0)
            root.source.audio.muted = false;
        root.source.audio.volume = clamped;
    }

    function adjustVolume(delta, triggerOsd = true) {
        setVolume(root.volume + delta, triggerOsd);
    }

    function toggleMute(triggerOsd = true) {
        if (!root.sink || !root.sink.audio)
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
        if (!root.source || !root.source.audio)
            return;
        root.source.audio.muted = !root.source.audio.muted;
    }

    // Live audio energy (0.0..1.0) for music-reactive wave background
    readonly property bool anyMediaPlaying: {
        const list = Mpris.players.values;
        if (!list)
            return false;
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

    Process {
        id: levelProc
        running: root.visualizerNeeded
        command: [
            "python3", "-u", "-c",
            "import sys, struct, math, subprocess, signal\n"
            + "N = 266\n"
            + "smooth = 0.0\n"
            + "peak = 0.04\n"
            + "proc = subprocess.Popen(\n"
            + "    ['parec', '-d', '@DEFAULT_MONITOR@', '--rate=8000', '--channels=1', '--format=s16le', '--latency-msec=33'],\n"
            + "    stdout=subprocess.PIPE, stderr=subprocess.DEVNULL\n"
            + ")\n"
            + "def _stop(*_):\n"
            + "    proc.terminate()\n"
            + "    sys.exit(0)\n"
            + "signal.signal(signal.SIGTERM, _stop)\n"
            + "signal.signal(signal.SIGINT, _stop)\n"
            + "try:\n"
            + "    buf = proc.stdout\n"
            + "    while True:\n"
            + "        raw = buf.read(N * 2)\n"
            + "        if len(raw) < N * 2:\n"
            + "            break\n"
            + "        samples = struct.unpack('<' + 'h' * N, raw)\n"
            + "        rms = math.sqrt(sum(s * s for s in samples) / N) / 32768.0\n"
            + "        peak = max(0.015, peak * 0.99, rms)\n"
            + "        norm = min(1.0, (rms / peak) ** 0.8)\n"
            + "        alpha = 0.55 if norm > smooth else 0.18\n"
            + "        smooth = smooth * (1.0 - alpha) + norm * alpha\n"
            + "        print(f'{smooth:.3f}', flush=True)\n"
            + "except (BrokenPipeError, KeyboardInterrupt, SystemExit):\n"
            + "    pass\n"
            + "finally:\n"
            + "    proc.terminate()\n"
            + "    try:\n"
            + "        proc.wait(timeout=1)\n"
            + "    except subprocess.TimeoutExpired:\n"
            + "        proc.kill()\n"
        ]

        stdout: SplitParser {
            onRead: line => {
                const v = parseFloat(line.trim());
                if (!isNaN(v))
                    root.audioLevel = Math.max(0.0, Math.min(1.0, v));
            }
        }

        onExited: root.audioLevel = 0.0
    }
}
