import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "CommandRouter.js" as CommandRouter
import "EntryInput.js" as EntryInput
import "StarcatchCommands.js" as StarcatchCommands

/// QuickInput — 底部快速输入组件
/// Pipe 模式快速捕获灵感、待办、日志到 Starcatch
/// 支持 :command 模式（:q/:r/:s/:todo/:idea/:log/:help）
Item {
    id: root

    readonly property int mainRowHeight: cfg.controlHeight
    readonly property int attachmentRowHeight: cfg.compactControlHeight
    implicitHeight: logImageInputVisible ? mainRowHeight + attachmentRowHeight : mainRowHeight
    property bool inputActive: textInput.activeFocus || logImageField.activeFocus
    property bool cmdMode: false
    property bool submitting: false
    property int commandTimeoutMs: 15000
    readonly property bool attachmentBusy: clipboardImagePaste.busy
    readonly property bool busy: root.submitting || root.attachmentBusy
    readonly property bool compact: width < 320
    readonly property bool logImageInputVisible: !cmdMode && typeSelector.typeModels[typeSelector.currentIndex].type === "log"
    readonly property string pipeHelperPath: Quickshell.shellDir + "/src/starcatch-pipe.sh"

    // 供列表的 vim `o` 调用：聚焦输入框（进入 insert mode）
    function focusInput() { textInput.forceActiveFocus(); }

    // 底部所有类型切换入口都写入 Panel 的唯一 tab 状态。
    function setTypeIndex(index) {
        if (root.busy) return;
        var len = typeSelector.typeModels.length;
        if (len === 0) return;
        var next = Number(index);
        if (!isFinite(next)) return;
        next = Math.max(0, Math.min(len - 1, Math.floor(next)));
        panel.setMainTab(next);
    }

    // 供列表的 vim `:` 调用：进命令模式（设 ":" 自动触发 onTextChanged）
    function enterCommandMode() {
        if (root.busy) return;
        textInput.text = ":";
        textInput.forceActiveFocus();
    }

    function splitImagePaths(text) {
        return EntryInput.splitImagePaths(text);
    }

    function parseLogInput(raw) {
        return EntryInput.parseLogInput(raw);
    }

    function parseLogTokens(raw, collectContent) {
        return EntryInput.parseLogTokens(raw, collectContent);
    }

    function buildLogAddCommand(inputText, imageText) {
        var payload = EntryInput.buildLogPayload(inputText, imageText);
        if (!payload) return null;
        if (payload.error) return payload;

        return {
            command: StarcatchCommands.logAddCommand(
                cfg.starcatchPath,
                payload.content,
                payload.mood,
                payload.tags,
                payload.project,
                payload.images
            )
        };
    }

    // 面板打开时延迟聚焦，配合滑入动画
    Connections {
        target: panel
        function onPanelVisibleChanged() {
            if (panel.panelVisible) {
                focusTimer.start();
            }
        }
    }

    Timer {
        id: focusTimer
        interval: cfg.animationDuration
        repeat: false
        onTriggered: {
            if (panel.panelVisible && !root.submitting) textInput.forceActiveFocus();
        }
    }

    ClipboardImagePaste {
        id: clipboardImagePaste
        toastTarget: panel
        onImageCaptured: function(path) {
            logImageField.text = clipboardImagePaste.appendPath(logImageField.text, path);
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: theme ? Qt.rgba(theme.surface0.r, theme.surface0.g, theme.surface0.b, 0.6) : "#313244"
        border.width: 1
        border.color: root.inputActive
            ? (theme ? Qt.rgba(theme.blue.r, theme.blue.g, theme.blue.b, 0.4) : Qt.rgba(0.54, 0.71, 0.98, 0.4))
            : (theme ? Qt.rgba(theme.surface1.r, theme.surface1.g, theme.surface1.b, 0.3) : Qt.rgba(0.27, 0.34, 0.38, 0.3))

        // ── 命令模式候选列表（显示在输入框上方） ──
        ColumnLayout {
            id: cmdPanel
            anchors.bottom: parent.top
            anchors.bottomMargin: 4
            anchors.left: parent.left
            anchors.right: parent.right
            visible: root.cmdMode
            spacing: 1

            property var allCommands: CommandRouter.allCommands()
            property var candidates: allCommands
            property int selectedIndex: 0

            function filter(text) {
                // 取 ":" 之后、空格前的首段作为命令名，忽略后续参数；
                // 同时支持包含匹配（:a → :idea），更符合 vim 模糊回忆
                candidates = CommandRouter.filterCommands(text, allCommands);
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: Math.max(32, cmdList.count * 26 + 8)
                radius: 8
                color: Qt.rgba(theme.surface0.r, theme.surface0.g, theme.surface0.b, 0.95)
                border.width: 1
                border.color: Qt.rgba(theme.surface1.r, theme.surface1.g, theme.surface1.b, 0.4)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 4
                    spacing: 1
                    Repeater {
                        id: cmdList
                        model: cmdPanel.candidates

                        delegate: Rectangle {
                            required property var modelData
                            required property int index

                            Layout.fillWidth: true
                            height: 24
                            radius: 4
                            color: index === cmdPanel.selectedIndex
                                ? Qt.rgba(theme.blue.r, theme.blue.g, theme.blue.b, 0.25)
                                : "transparent"

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                spacing: 8
                                Text {
                                    text: modelData.cmd
                                    color: index === cmdPanel.selectedIndex ? theme.blue : theme.text
                                    font.pixelSize: cfg.fontSmall
                                    font.bold: true
                                }
                                Text {
                                    text: modelData.desc
                                    color: theme.subtext1
                                    font.pixelSize: cfg.fontTiny
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    cmdPanel.selectedIndex = index;
                                    textInput.executeCommand(modelData.cmd);
                                }
                            }
                        }
                    }

                    Text {
                        visible: cmdPanel.candidates.length === 0
                        text: "无匹配命令"
                        color: theme.subtext1
                        font.pixelSize: cfg.fontSmall
                        Layout.fillWidth: true
                        Layout.preferredHeight: 24
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: root.mainRowHeight
                Layout.leftMargin: 10
                Layout.rightMargin: 6
                spacing: 6

            // 模式徽章（vim 风格 INSERT/NORMAL/CMD）
            Text {
                text: root.submitting ? "提交中…" : root.cmdMode ? "⌨ CMD"
                    : (root.inputActive ? "✎ INSERT" : "▸ NORMAL")
                color: root.cmdMode ? (theme ? theme.blue : "#89b4fa")
                    : (root.inputActive ? (theme ? theme.green : "#a6e3a1")
                                        : (theme ? theme.subtext1 : "#a6adc8"))
                font.pixelSize: cfg.fontTiny
                font.bold: true
                visible: !root.compact || root.submitting
                Layout.preferredWidth: Math.max(64, implicitWidth)
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }

            // 类型选择指示器
            Text {
                text: typeSelector.typeModels[typeSelector.currentIndex].icon
                font.pixelSize: cfg.fontMedium
                visible: !root.cmdMode && !root.compact
            }

            // 快速输入框
            TextField {
                id: textInput
                objectName: "captureText"
                readOnly: root.submitting
                Layout.fillWidth: true
                verticalAlignment: Text.AlignVCenter
                color: theme ? theme.text : "#cdd6f4"
                placeholderTextColor: theme ? theme.subtext1 : "#a6adc8"
                placeholderText: root.cmdMode ? "命令" : "快速捕获..."
                font.pixelSize: cfg.fontBase
                clip: true
                activeFocusOnPress: true
                background: null

                property string rawText: ""

                onTextChanged: {
                    rawText = text;
                    if (text === ":") {
                        root.cmdMode = true;
                        cmdPanel.selectedIndex = 0;
                        cmdPanel.filter(":");
                    } else if (root.cmdMode) {
                        if (text.length > 0 && text[0] === ":") {
                            cmdPanel.filter(text);
                            cmdPanel.selectedIndex = 0;
                            if (cmdPanel.selectedIndex >= cmdPanel.candidates.length) {
                                cmdPanel.selectedIndex = cmdPanel.candidates.length - 1;
                            }
                        } else {
                            root.cmdMode = false;
                        }
                    }
                }

                // Tab 切换类型 / 切换命令候选；vim/emacs 文本编辑绑定
                Keys.onPressed: function(event) {
                    if (root.submitting) {
                        if (event.key === Qt.Key_Escape) panel.focusCurrentList();
                        event.accepted = true;
                        return;
                    }
                    if (clipboardImagePaste.isPasteShortcut(event)) {
                        clipboardImagePaste.requestPaste(textInput, root.logImageInputVisible);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Tab) {
                        event.accepted = true;
                        var shift = event.modifiers & Qt.ShiftModifier;
                        if (root.cmdMode && cmdPanel.candidates.length > 0) {
                            var len = cmdPanel.candidates.length;
                            cmdPanel.selectedIndex = (cmdPanel.selectedIndex + (shift ? -1 : 1) + len) % len;
                        } else {
                            var tlen = typeSelector.typeModels.length;
                            root.setTypeIndex((typeSelector.currentIndex + (shift ? -1 : 1) + tlen) % tlen);
                        }
                    } else if (event.key === Qt.Key_Down && root.cmdMode) {
                        cmdPanel.selectedIndex = Math.min(cmdPanel.selectedIndex + 1, cmdPanel.candidates.length - 1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Up && root.cmdMode) {
                        cmdPanel.selectedIndex = Math.max(cmdPanel.selectedIndex - 1, 0);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Escape && root.cmdMode) {
                        textInput.text = "";
                        root.cmdMode = false;
                        panel.switchToEnglishIme();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Escape && !root.cmdMode) {
                        // vim: Esc 从 insert mode 返回 normal mode（列表），保留未提交草稿。
                        panel.focusCurrentList();
                        panel.switchToEnglishIme();
                        event.accepted = true;
                    } else if (panel.handleEmacsEdit(textInput, event)) {
                        return;
                    }
                }

                function clearCommandInput(restoreFocus) {
                    textInput.text = "";
                    root.cmdMode = false;
                    if (restoreFocus) textInput.forceActiveFocus();
                }

                function executeCommand(cmd) {
                    if (root.busy) return;
                    var action = CommandRouter.resolve(cmd);
                    switch (action.type) {
                    case "close":
                        panel.panelVisible = false;
                        clearCommandInput(false);
                        return;
                    case "reload":
                        panel.reloadData();
                        panel.showToast("🔄 刷新中...");
                        break;
                    case "settings":
                        if (settingsPanel.visible) settingsPanel.close();
                        else settingsPanel.open();
                        clearCommandInput(false);
                        return;
                    case "setType":
                        root.setTypeIndex(action.index);
                        break;
                    case "open":
                        panel.openCurrentItem();
                        clearCommandInput(false);
                        return;
                    case "edit":
                        panel.editCurrentItem();
                        clearCommandInput(false);
                        return;
                    case "delete":
                        panel.deleteCurrentItem();
                        break;
                    case "copy":
                        panel.copyCurrentItem();
                        break;
                    case "todoAction":
                        panel.runCurrentTodoAction(action.action);
                        break;
                    case "help":
                        panel.openHelp();
                        clearCommandInput(false);
                        return;
                    default:
                        panel.showToast("⚠️ 未知命令 " + action.name + " · :help 查看全部");
                        clearCommandInput(true);
                        return;
                    }
                    clearCommandInput(true);
                }

                function executeSelected() {
                    if (cmdPanel.selectedIndex >= 0 && cmdPanel.selectedIndex < cmdPanel.candidates.length) {
                        executeCommand(cmdPanel.candidates[cmdPanel.selectedIndex].cmd);
                    }
                }

                function submit() {
                    if (root.busy) {
                        panel.showToast(root.submitting ? "⏳ 捕获中..." : "⏳ 正在读取剪贴板，请稍后提交");
                        return;
                    }
                    if (root.cmdMode) {
                        if (cmdPanel.candidates.length === 0) {
                            panel.showToast("⚠️ 未知命令 · :help 查看全部");
                            textInput.text = "";
                            root.cmdMode = false;
                            return;
                        }
                        executeSelected();
                        return;
                    }
                    var inputText = textInput.text.trim();
                    if (inputText === "") return;

                    if (inputText[0] === ":") {
                        executeCommand(inputText.split(" ")[0]);
                        return;
                    }

                    var type = typeSelector.typeModels[typeSelector.currentIndex].type;

                    var logCommand = type === "log" ? root.buildLogAddCommand(inputText, logImageField.text) : null;
                    if (logCommand && logCommand.error) {
                        panel.showToast("⚠️ " + logCommand.error);
                        return;
                    }

                    var command = logCommand && logCommand.command
                        ? logCommand.command : StarcatchCommands.pipeCommand(
                            root.pipeHelperPath, cfg.starcatchPath, type, inputText
                        );
                    root.submitting = true;
                    pipeProc.start(command, { type: type, paths: type === "log"
                        ? clipboardImagePaste.ownedPaths.slice() : [] });
                }

                Keys.onReturnPressed: submit()
            }

            // 类型切换按钮
            Button {
                id: typeSelector
                enabled: !root.busy
                property var typeModels: [
                    { type: "todo", label: "📋 待办", icon: "📋" },
                    { type: "idea", label: "💭 灵感", icon: "💭" },
                    { type: "log",  label: "📓 日志", icon: "📓" }
                ]
                readonly property int currentIndex: panel.activeTabIndex
                Layout.preferredWidth: root.compact ? cfg.iconButtonSize : implicitWidth

                function indexFromType(type) {
                    for (var i = 0; i < typeModels.length; i++) {
                        if (typeModels[i].type === type) return i;
                    }
                    return 0;
                }

                contentItem: Text {
                    text: root.compact ? typeSelector.typeModels[typeSelector.currentIndex].icon
                        : typeSelector.typeModels[typeSelector.currentIndex].label
                    color: theme ? theme.subtext0 : "#a6adc8"
                    font.pixelSize: cfg.fontSmall
                }

                flat: true
                ToolTip.visible: hovered
                ToolTip.text: typeModels[currentIndex].label
                onClicked: {
                    root.setTypeIndex((typeSelector.currentIndex + 1) % typeSelector.typeModels.length);
                }

                background: Rectangle {
                    radius: 6
                    color: parent.hovered && theme
                        ? Qt.rgba(theme.surface1.r, theme.surface1.g, theme.surface1.b, 0.5)
                        : "transparent"
                }
            }

            }

            RowLayout {
                id: imageRow
                Layout.fillWidth: true
                Layout.preferredHeight: root.attachmentRowHeight
                Layout.leftMargin: 10
                Layout.rightMargin: 6
                spacing: 6
                visible: root.logImageInputVisible

                Text {
                    text: "📎"
                    color: theme ? theme.subtext1 : "#a6adc8"
                    font.pixelSize: cfg.fontSmall
                    Layout.preferredWidth: 64
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                TextField {
                    id: logImageField
                    objectName: "captureImages"
                    readOnly: root.submitting
                    Layout.fillWidth: true
                    color: theme ? theme.text : "#cdd6f4"
                    placeholderTextColor: theme ? theme.subtext1 : "#a6adc8"
                    placeholderText: "图片路径，或 Ctrl+V 粘贴图片"
                    font.pixelSize: cfg.fontSmall
                    verticalAlignment: Text.AlignVCenter
                    background: null
                    onAccepted: textInput.submit()
                    Keys.onPressed: function(event) {
                        if (root.submitting) {
                            if (event.key === Qt.Key_Escape) panel.focusCurrentList();
                            event.accepted = true;
                            return;
                        }
                        if (clipboardImagePaste.isPasteShortcut(event)) {
                            clipboardImagePaste.requestPaste(logImageField, true);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Escape) {
                            if (logImageField.text !== "") {
                                clipboardImagePaste.cleanupAll();
                                logImageField.text = "";
                            } else {
                                textInput.forceActiveFocus();
                            }
                            panel.switchToEnglishIme();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Tab) {
                            textInput.forceActiveFocus();
                            event.accepted = true;
                        } else {
                            panel.handleEmacsEdit(logImageField, event);
                        }
                    }
                }

                Button {
                    flat: true
                    enabled: !root.busy
                    visible: logImageField.text !== ""
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24
                    onClicked: {
                        clipboardImagePaste.cleanupAll();
                        logImageField.text = "";
                    }
                    contentItem: Text {
                        text: "✕"
                        color: theme ? theme.subtext1 : "#a6adc8"
                        font.pixelSize: cfg.fontTiny
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    background: Rectangle {
                        radius: 6
                        color: parent.hovered && theme
                            ? Qt.rgba(theme.surface1.r, theme.surface1.g, theme.surface1.b, 0.5)
                            : "transparent"
                    }
                }
            }
        }

        // pipe 写入 Process：写入完成后再刷新对应列表，避免读到写入前的旧数据；
        // 失败时通过 panel 的 toast 给用户反馈。
        CommandProcess {
            id: pipeProc
            timeoutMs: root.commandTimeoutMs
            onFinished: function(context, exitCode, output, error, outcome) {
                root.submitting = false;
                if (outcome !== "success") {
                    var detail = error.trim();
                    panel.showToast(outcome === "timeout" ? "⚠️ 提交结果未确认，请核对列表后再试"
                        : outcome === "startFailed" ? "❌ 无法启动 Starcatch，请检查可执行文件路径"
                        : "❌ 捕获失败" + (detail ? "：" + detail.split("\n")[0] : "（退出码 " + exitCode + "）"));
                    if (outcome === "timeout") panel.reloadData(context.type);
                } else {
                    textInput.text = "";
                    if (context.type === "log") {
                        logImageField.text = "";
                        clipboardImagePaste.cleanupPaths(context.paths);
                    }
                    panel.showToast("✨ 已捕获");
                    panel.reloadData(context.type);
                }
                if (panel.panelVisible && root.inputActive) textInput.forceActiveFocus();
            }
        }
    }
}
