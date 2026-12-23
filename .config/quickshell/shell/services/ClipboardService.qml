pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property int maxItems: 40
    property var items: [] // [{ id, text, preview, pinned, time }]
    property int _nextId: 1
    property string _ignoreNextText: ""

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
        if (raw === root._ignoreNextText) {
            root._ignoreNextText = "";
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

        const combined = pinned.concat(unpinned).slice(0, root.maxItems);
        root.items = combined;
    }

    function copyText(text) {
        if (!text)
            return;
        root._ignoreNextText = text;
        if (copyProc.running)
            copyProc.running = false;
        copyProc.command = ["wl-copy", "--", text];
        copyProc.running = true;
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
        const next = [];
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

    Process {
        id: copyProc
    }

    // Watch Wayland clipboard changes via wl-paste --watch wrapped safely in python3
    Process {
        id: watchProc
        running: true
        command: [
            "python3", "-u", "-c",
            "import sys, json, subprocess, signal\n"
            + "proc = subprocess.Popen(\n"
            + "    ['wl-paste', '--type', 'text', '--watch', 'python3', '-u', '-c',\n"
            + "     'import sys, json; d = sys.stdin.read(); print(json.dumps(d), flush=True) if d else None'],\n"
            + "    stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True\n"
            + ")\n"
            + "def _stop(*_):\n"
            + "    proc.terminate()\n"
            + "    sys.exit(0)\n"
            + "signal.signal(signal.SIGTERM, _stop)\n"
            + "signal.signal(signal.SIGINT, _stop)\n"
            + "try:\n"
            + "    for line in proc.stdout:\n"
            + "        line = line.strip()\n"
            + "        if line:\n"
            + "            print(line, flush=True)\n"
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
