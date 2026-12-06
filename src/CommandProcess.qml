import QtQuick
import Quickshell
import Quickshell.Io

// One request owns the process until it has exited, including cancellation.
Item {
    id: root

    property int timeoutMs: 15000
    readonly property bool busy: request !== null
    property var request: null
    property bool started: false
    property string outcome: ""
    property bool settling: false

    signal finished(var context, int exitCode, string output, string error, string outcome)

    function start(command, context) {
        if (busy) return false;
        request = context;
        started = false;
        outcome = "";
        settling = false;
        process.command = command;
        deadline.restart();
        process.running = true;
        startCheck.restart();
        return true;
    }

    function cancel() {
        if (!busy || settling) return;
        outcome = "cancelled";
        stopProcess();
    }

    function stopProcess() {
        process.running = false;
        if (busy) stopCheck.restart();
    }

    function settle(exitCode, exitStatus) {
        if (!busy || settling) return;
        settling = true;
        var context = request;
        var result = outcome || (exitCode === 0 && exitStatus === 0 ? "success" : "error");
        var output = root.started ? stdout.text : "";
        var error = root.started ? stderr.text : "";
        deadline.stop();
        startCheck.stop();
        stopCheck.stop();
        // Never launch the next command inside the previous Process exit handler.
        Qt.callLater(function() {
            root.request = null;
            root.settling = false;
            root.finished(context, exitCode, output, error, result);
        });
    }

    Process {
        id: process
        stdout: StdioCollector { id: stdout }
        stderr: StdioCollector { id: stderr }
        onStarted: root.started = true
        onExited: function(exitCode, exitStatus) { root.settle(exitCode, exitStatus); }
    }

    Timer {
        id: startCheck
        interval: 50
        repeat: true
        onTriggered: {
            if (root.started) {
                stop();
            } else if (!process.running) {
                if (!root.outcome) root.outcome = "startFailed";
                root.settle(-1, 1);
            }
        }
    }

    Timer {
        id: deadline
        interval: Math.max(1, root.timeoutMs)
        onTriggered: {
            if (!root.busy) return;
            root.outcome = "timeout";
            root.stopProcess();
        }
    }

    Timer {
        id: stopCheck
        interval: 500
        onTriggered: {
            if (!root.busy) return;
            if (process.running && process.processId > 0) {
                Quickshell.execDetached(["kill", "-KILL", String(process.processId)]);
            } else if (!root.started) {
                root.settle(-1, 1);
            }
        }
    }
}
