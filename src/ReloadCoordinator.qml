import QtQuick
import Quickshell
import Quickshell.Io
import "EntryMapper.js" as EntryMapper
import "StarcatchCommands.js" as StarcatchCommands

/// ReloadCoordinator — Starcatch 三类数据的并行刷新、超时和结果映射。
// ── 数据获取器 ──
Item {
    id: root

    property string starcatchPath: "starcatch"
    property int logFilterDays: 3
    property int ideaFilterDays: 7
    property int logsLoadedDays: -1
    property int logRevision: 0
    property int ideasLoadedDays: -1
    property int ideaRevision: 0
    property bool ready: false
    property int commandTimeoutMs: 15000
    property int activeTabIndex: 0
    property bool panelVisible: false

    property var todos: []
    property var ideas: []
    property var logs: []
    property bool loading: false
    property bool todoLoading: false
    property bool ideaLoading: false
    property bool logLoading: false
    property int pendingCount: 0
    property string queuedReloadType: ""
    // 三个独立 error 属性，避免并行 Process 互相覆盖；
    // 聚合 error 只读属性供 UI 显示（优先 todo → idea → log）。
    property string todoError: ""
    property string ideaError: ""
    property string logError: ""
    readonly property string error: todoError || ideaError || logError
    readonly property string activeError: root.activeTabIndex === 0 ? todoError
        : root.activeTabIndex === 1 ? ideaError : logError
    readonly property string activeReloadType: root.activeTabIndex === 0 ? "todo"
            : root.activeTabIndex === 1 ? "idea" : "log"

    Component.onCompleted: ready = true
    onLogFilterDaysChanged: logRevision++
    onIdeaFilterDaysChanged: {
        ideaRevision++;
        if (ready) reload("idea");
    }

    function normalizeLogFilterDays(value) {
        var days = Number(value);
        return days === 0 || days === 1 || days === 3 || days === 7 || days === 30 ? days : 3;
    }

    function reload(type) {
        var normalized = normalizeReloadType(type);
        if (pendingCount > 0) {
            queueReload(normalized);
            return;
        }
        startReload(normalized);
    }

    function startReload(type) {
        loading = true;
        pendingCount = 0;
        todoLoading = false;
        ideaLoading = false;
        logLoading = false;

        if (type === "todo") {
            todoError = "";
            fetchTodos();
        } else if (type === "idea") {
            ideaError = "";
            fetchIdeas();
        } else if (type === "log") {
            logError = "";
            fetchLogs();
        } else {
            todoError = "";
            ideaError = "";
            logError = "";
            fetchTodos();
            fetchIdeas();
            fetchLogs();
        }

        if (pendingCount === 0) loading = false;
    }

    function normalizeReloadType(type) {
        if (type === "todo" || type === "idea" || type === "log") return type;
        return "all";
    }

    function queueReload(type) {
        var next = normalizeReloadType(type);
        if (queuedReloadType === "") {
            queuedReloadType = next;
        } else if (queuedReloadType !== next) {
            queuedReloadType = "all";
        }
    }

    function drainQueuedReload() {
        if (queuedReloadType === "") return;
        var next = queuedReloadType;
        queuedReloadType = "";
        startReload(next);
    }

    function fetchTodos() {
        pendingCount++;
        todoLoading = true;
        todoProcess.start(StarcatchCommands.listCommand(root.starcatchPath, "todo"), { type: "todo" });
    }

    function fetchIdeas() {
        pendingCount++;
        ideaLoading = true;
        ideaProcess.start(StarcatchCommands.listCommand(root.starcatchPath, "idea", root.ideaFilterDays),
            { type: "idea", days: root.ideaFilterDays, revision: root.ideaRevision });
    }

    function fetchLogs() {
        var days = root.normalizeLogFilterDays(root.logFilterDays);
        pendingCount++;
        logLoading = true;
        logProcess.start(StarcatchCommands.listCommand(root.starcatchPath, "log", days),
            { type: "log", days: days, revision: root.logRevision });
    }

    function firstLine(text) {
        var trimmed = (text || "").trim();
        return trimmed ? trimmed.split("\n")[0] : "";
    }

    function emptyMessage(type) {
        if (type === "todo") return "待办数据为空，请确认 Starcatch 可用";
        if (type === "idea") return "灵感数据为空，请确认 Starcatch 可用";
        return "日志数据为空，请确认 Starcatch 可用";
    }

    function failureMessage(type, exitCode, stderrText) {
        var detail = firstLine(stderrText);
        var prefix = type === "todo" ? "待办获取失败"
            : type === "idea" ? "灵感获取失败"
            : "日志获取失败";
        return prefix + (detail ? "：" + detail : "（退出码 " + exitCode + "）");
    }

    function parseFailureMessage(type, err) {
        var prefix = type === "todo" ? "待办解析失败"
            : type === "idea" ? "灵感解析失败"
            : "日志解析失败";
        return prefix + "：" + err.message;
    }

    function setFetchError(type, msg) {
        if (type === "todo") todoError = msg;
        else if (type === "idea") ideaError = msg;
        else logError = msg;
    }

    function setFetchItems(type, value) {
        if (type === "todo") todos = value;
        else if (type === "idea") ideas = value;
        else logs = value;
    }

    function setTypeLoading(type, value) {
        if (type === "todo") todoLoading = value;
        else if (type === "idea") ideaLoading = value;
        else if (type === "log") logLoading = value;
    }

    function handleFetchDone(context, exitCode, stdoutText, stderrText, outcome) {
        var type = context.type;
        setTypeLoading(type, false);
        if (type === "idea" && context.revision !== root.ideaRevision) {
            checkDone();
            return;
        }
        if (type === "log" && context.revision !== root.logRevision) {
            checkDone();
            return;
        }

        var out = (stdoutText || "").trim();

        if (outcome !== "success") {
            var message = outcome === "timeout" ? "数据获取超时，请重试"
                : outcome === "startFailed" ? "无法启动 Starcatch，请检查可执行文件路径"
                : failureMessage(type, exitCode, stderrText);
            setFetchError(type, message + "（保留上次列表）");
            checkDone();
            return;
        }

        if (!out) {
            setFetchError(type, emptyMessage(type));
            checkDone();
            return;
        }

        try {
            var raw = type === "idea" ? EntryMapper.parseIdeaListJson(out, context.days)
                : EntryMapper.parseListJson(out);
            if (type === "todo") setFetchItems(type, EntryMapper.mapTodos(raw));
            else if (type === "idea") {
                setFetchItems(type, EntryMapper.mapIdeas(raw));
                root.ideasLoadedDays = context.days;
            }
            else {
                setFetchItems(type, EntryMapper.mapLogs(raw));
                root.logsLoadedDays = context.days;
            }
            setFetchError(type, "");
        } catch (e) {
            setFetchError(type, parseFailureMessage(type, e));
        }

        checkDone();
    }

    CommandProcess {
        id: todoProcess
        timeoutMs: root.commandTimeoutMs
        onFinished: function(context, exitCode, output, error, outcome) {
            root.handleFetchDone(context, exitCode, output, error, outcome);
        }
    }

    CommandProcess {
        id: ideaProcess
        timeoutMs: root.commandTimeoutMs
        onFinished: function(context, exitCode, output, error, outcome) {
            root.handleFetchDone(context, exitCode, output, error, outcome);
        }
    }

    CommandProcess {
        id: logProcess
        timeoutMs: root.commandTimeoutMs
        onFinished: function(context, exitCode, output, error, outcome) {
            root.handleFetchDone(context, exitCode, output, error, outcome);
        }
    }

    function checkDone() {
        pendingCount--;
        if (pendingCount <= 0) {
            pendingCount = 0;
            loading = false;
            drainQueuedReload();
        }
    }

    // 自动刷新（面板可见期间 30s 循环）
    Timer {
        id: autoRefreshTimer
        running: root.panelVisible
        interval: 30000
        repeat: true
        onTriggered: {
            if (root.panelVisible) root.reload();
        }
    }

}
