pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property int maxItems: 40
    readonly property int maxEntryBytes: 262144 // 256 KiB
    property var items: [] // [{ id, text, preview, pinned, time }]
    property int _nextId: 1
    property string _ignoreNextText: ""
    property string _pendingCopyText: ""
    property bool _hasPendingCopy: false
    property int _watchRestartDelayMs: 500

    function _formatTime() {
        const d = new Date();
        const h = d.getHours();
        const m = d.getMinutes();
        return (h < 10 ? "0" : "") + h + ":" + (m < 10 ? "0" : "") + m;
    }

    function _makePreview(text) {
        return text.replace(/\s+/g, " ").trim().substring(0, 140);
    }

    function _recordText(raw) {
        if (!raw || raw.trim() === "")
            return;
        if (raw.length > root.maxEntryBytes)
            return;
        if (raw === root._ignoreNextText) {
            root._ignoreNextText = "";
            ignoreClearTimer.stop();
            return;
        }

        const existing = root.items.slice();
        let wasPinned = false;
        const filtered = [];
        for (let i = 0; i < existing.length; ++i) {
            if (existing[i].text === raw) {
                wasPinned = existing[i].pinned;
                continue;
            }
            filtered.push(existing[i]);
        }

        const entry = {
            id: root._nextId++,
            text: raw,
            preview: root._makePreview(raw),
            pinned: wasPinned,
            time: root._formatTime()
        };

        const pinned = [];
        const unpinned = [];
        if (entry.pinned)
            pinned.push(entry);
        else
            unpinned.push(entry);

        for (let i = 0; i < filtered.length; ++i) {
            if (filtered[i].pinned)
                pinned.push(filtered[i]);
            else
                unpinned.push(filtered[i]);
        }

        root.items = pinned.concat(unpinned).slice(0, root.maxItems);
    }

    function _startCopy(text) {
        root._ignoreNextText = text;
        ignoreClearTimer.restart();
        copyProc.textToWrite = text;
        copyProc.stdinEnabled = true;
        copyProc.running = true;
    }

    function copyText(text) {
        if (!text)
            return;
        if (copyProc.running) {
            root._pendingCopyText = text;
            root._hasPendingCopy = true;
            return;
        }
        root._startCopy(text);
    }

    function selectItem(itemId) {
        for (let i = 0; i < root.items.length; ++i) {
            if (root.items[i].id === itemId) {
                root.copyText(root.items[i].text);
                return;
            }
        }
    }

    function togglePin(itemId) {
        const pinned = [];
        const unpinned = [];
        for (let i = 0; i < root.items.length; ++i) {
            const it = root.items[i];
            const copy = {
                id: it.id,
                text: it.text,
                preview: it.preview,
                pinned: it.id === itemId ? !it.pinned : it.pinned,
                time: it.time
            };
            if (copy.pinned)
                pinned.push(copy);
            else
                unpinned.push(copy);
        }
        root.items = pinned.concat(unpinned);
    }

    function removeItem(itemId) {
        root.items = root.items.filter(it => it.id !== itemId);
    }

    function clearUnpinned() {
        root.items = root.items.filter(it => it.pinned);
    }

    function clearAll() {
        root.items = [];
    }

    Timer {
        id: ignoreClearTimer
        interval: 1500
        repeat: false
        onTriggered: root._ignoreNextText = ""
    }

    Process {
        id: copyProc
        command: ["wl-copy"]
        stdinEnabled: true
        property string textToWrite: ""

        onStarted: {
            if (textToWrite.length > 0)
                write(textToWrite);
            stdinEnabled = false;
        }
        onExited: code => {
            if (code !== 0) {
                root._ignoreNextText = "";
                ignoreClearTimer.stop();
            }
            if (root._hasPendingCopy) {
                const next = root._pendingCopyText;
                root._pendingCopyText = "";
                root._hasPendingCopy = false;
                root._startCopy(next);
            }
        }
    }

    Timer {
        id: watchRestartTimer
        interval: root._watchRestartDelayMs
        repeat: false
        onTriggered: {
            if (!watchProc.running)
                watchProc.running = true;
        }
    }

    // Watch Wayland clipboard changes via wl-paste -n --watch (capped at maxEntryBytes)
    Process {
        id: watchProc
        running: true
        command: [
            "wl-paste", "-n", "--type", "text", "--watch",
            "python3", "-u", "-c",
            "import sys, json\n"
            + "LIMIT = " + root.maxEntryBytes + "\n"
            + "d = sys.stdin.buffer.read(LIMIT + 1)\n"
            + "if d and len(d) <= LIMIT:\n"
            + "    print(json.dumps(d.decode('utf-8', 'replace')), flush=True)\n"
        ]

        onStarted: root._watchRestartDelayMs = 500
        onExited: {
            root._watchRestartDelayMs = Math.min(30000, root._watchRestartDelayMs * 2);
            watchRestartTimer.restart();
        }

        stdout: SplitParser {
            onRead: line => {
                const s = line.trim();
                if (!s)
                    return;
                try {
                    const decoded = JSON.parse(s);
                    if (typeof decoded === "string")
                        root._recordText(decoded);
                } catch (e) {
                    // Ignore malformed lines
                }
            }
        }
    }
}
