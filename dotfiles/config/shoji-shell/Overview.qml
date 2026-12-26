pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Window overview (four-finger swipe up), driven by ShojiWM's IPC.
//
// ShojiWM flies the real windows into rows and broadcasts overview.changed
// with the place of each one. This singleton keeps that state for the
// per-output WindowOverview layer, which only catches the click, and answers
// with overview.close (optionally naming the window to switch to).
//
// A singleton because the socket connection is shared by the per-output layers.
Singleton {
    id: root

    property bool open: false
    // { windowId, monitor, x, y, width, height, title } in global logical pixels.
    property var slots: []
    property int sequence: 0

    function send(method, params) {
        if (!socket.connected) return 0;
        const id = ++sequence;
        socket.write(JSON.stringify({ id: id, method: method, params: params || {} }) + "\n");
        socket.flush();
        return id;
    }

    function apply(state) {
        const list = state && state.open === true ? (state.slots || []) : [];
        slots = list;
        open = list.length > 0;
    }

    // Closes locally first: the layer holds the keyboard and the pointer, so it
    // must never wait for a compositor that stopped answering.
    function close(windowId) {
        apply(null);
        send("overview.close", windowId ? { windowId: windowId } : {});
    }

    IpcHandler {
        target: "overview"
        function toggle(): void { root.send("overview.toggle"); }
        function close(): void { root.close(""); }
        function status(): string {
            return JSON.stringify({ open: root.open, count: root.slots.length });
        }
    }

    Socket {
        id: socket
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/shojiwm-" + Quickshell.env("WAYLAND_DISPLAY") + ".sock"
        connected: true
        onConnectionStateChanged: {
            if (connected) root.send("overview.get");
            else root.apply(null);
        }
        parser: SplitParser {
            onRead: data => {
                try {
                    const message = JSON.parse(data);
                    if (message.event === "overview.changed") root.apply(message.payload);
                    else if (message.result && message.result.slots) root.apply(message.result);
                } catch (failure) {
                    console.warn("Window overview:", failure);
                }
            }
        }
    }
    Timer { interval: 1000; repeat: true; running: !socket.connected; onTriggered: socket.connected = true }
}
