//@ pragma UseQApplication
import QtQuick
import QtQuick.Controls
import QtTest
import Quickshell
import "src"

ShellRoot {
    FloatingWindow {
        id: window
        visible: true
        implicitWidth: 420
        implicitHeight: 900

        Item {
            id: panel
            anchors.fill: parent
            property bool panelVisible: true
            property int activeTabIndex: 0
            property string lastToast: ""
            property int reloads: 0
            property string lastReloadType: ""
            property var deletedItems: []
            property int editRequests: 0
            function showToast(message) { lastToast = message; }
            function reloadData(type) { reloads++; lastReloadType = type || "all"; }
            function handleEmacsEdit(field, event) { return false; }
            function switchToEnglishIme() {}
            function setMainTab(index) { if (!quickInput.busy) activeTabIndex = index; }
            function focusCurrentList() { ideaList.focusList(); }
            function focusList() { forceActiveFocus(); }
            function getDueDisplay(due) { return due || ""; }
            function openCurrentItem() { ideaList.openCurrentItem(); }
            function editCurrentItem() { editRequests++; ideaList.editCurrentItem(); }
            function deleteCurrentItem() { ideaList.deleteCurrentItem(); }
            function deleteItem(type, id, onSuccess) {
                deletedItems = deletedItems.concat([{ type: type, id: String(id) }]);
                if (typeof onSuccess === "function") onSuccess();
            }
            function copyCurrentItem() {}
            function runCurrentTodoAction(cmd) {}
            function openHelp() {}

            Colors { id: theme; config: cfg }
            Config { id: cfg }
            QuickInput { id: quickInput; width: parent.width; anchors.bottom: parent.bottom }
            EditPopup { id: editor }
            ReloadCoordinator { id: loader; starcatchPath: cfg.starcatchPath }
            CommandProcess { id: command }
            IdeaList { id: ideaList; width: parent.width; height: 500; visible: false }
            LogList { id: logList; width: parent.width; height: 500; visible: false }
            ClipboardImagePaste { id: clipboard; toastTarget: panel }
            Component { id: configComponent; Config {} }

            TestCase {
                id: tests
                name: "Runtime"
                when: window.visible
                property var processResults: []
                Connections {
                    target: command
                    function onFinished(context, exitCode, output, error, outcome) {
                        tests.processResults.push({
                            context: context,
                            output: output,
                            error: error,
                            outcome: outcome
                        });
                    }
                }
                onCompletedChanged: {
                    if (completed) console.log("RUNTIME_RESULT " + JSON.stringify({
                        passed: qtest_results.passCount, failed: qtest_results.failCount }));
                }
                function initTestCase() { tryCompare(cfg, "settingsLoaded", true); }
                function cleanup() {
                    tryCompare(quickInput, "submitting", false);
                    tryCompare(editor, "saving", false);
                    editor.dirty = false;
                    editor.close();
                    editor.commandTimeoutMs = 15000;
                    quickInput.commandTimeoutMs = 15000;
                    panel.panelVisible = true;
                    panel.activeTabIndex = 0;
                    panel.deletedItems = [];
                    panel.editRequests = 0;
                    panel.lastReloadType = "";
                    ideaList.visible = false;
                    ideaList.items = [];
                    ideaList.searchText = "";
                    ideaList.resetPendingDelete();
                    if (ideaList.detailPopupControl.visible) ideaList.detailPopupControl.close();
                    if (ideaList.editPopupControl.visible) {
                        ideaList.editPopupControl.dirty = false;
                        ideaList.editPopupControl.close();
                    }
                    logList.visible = false;
                    logList.items = [];
                    logList.resetPendingDelete();
                    if (logList.detailPopupControl.visible) logList.detailPopupControl.close();
                    field("captureText").text = "";
                    field("captureImages").text = "";
                    wait(50);
                }
                function field(name) {
                    return findChild(name.indexOf("edit") === 0 ? editor.contentItem : quickInput, name);
                }
                function waitLoad() {
                    tryCompare(editor, "loading", false);
                    verify(editor.loaded, editor.loadError);
                }
                function writeTheme(data, atomic = true) {
                    const dir = Quickshell.env("TEST_ROOT");
                    verify(!!dir && dir === cfg.homeDir);
                    const script = atomic
                        ? 'printf %s "$1" > "$2.tmp" && mv -f "$2.tmp" "$2"'
                        : 'printf %s "$1" > "$2"';
                    verify(command.start(["bash", "-c", script, "write-theme", data,
                                          dir + "/.config/star-panel/theme.json"], {}));
                    tryCompare(command, "busy", false);
                }
                function test_wallpaper_theme() {
                    const duration = cfg.animationDuration;
                    tryVerify(() => theme.blue.toString() === "#bbccdd");
                    cfg.animationDuration = 0;
                    writeTheme('{"blue":"#11aabb","base":"#241c1b"}');
                    tryVerify(() => theme.blue.toString() === "#11aabb", 1000);
                    compare(theme.progress, 1);
                    writeTheme('{"base":"#121917","blue":', false);
                    wait(120);
                    compare(theme.base.toString(), "#241c1b");
                    writeTheme('{"base":"#121917","blue":"oops"}');
                    wait(120);
                    compare(theme.base.toString(), "#241c1b");
                    cfg.animationDuration = 600;
                    writeTheme('{"blue":"#ee8833","base":"#221122"}', false);
                    tryVerify(() => theme.progress > 0 && theme.progress < 1, 1000);
                    compare(theme.previous.blue.toString(), "#11aabb");
                    verify(theme.blue.toString() !== "#11aabb" && theme.blue.toString() !== "#ee8833");
                    cfg.themeName = "latte";
                    compare(theme.blue.toString(), "#1e66f5");
                    writeTheme('{"blue":"#239ffd"}');
                    wait(450);
                    compare(theme.blue.toString(), "#1e66f5");
                    cfg.themeName = "";
                    tryVerify(() => theme.blue.toString() === "#239ffd", 1000);
                    verify(command.start(["rm", "--", cfg.settingsDir + "/theme.json"], {}));
                    tryCompare(command, "busy", false);
                    tryVerify(() => theme.blue.toString() === "#bbccdd", 1000);
                    writeTheme('{"blue":"#ff2299"}');
                    tryVerify(() => theme.blue.toString() === "#ff2299", 1000);
                    cfg.animationDuration = duration;
                }
                function test_process_outcomes() {
                    processResults = [];
                    verify(command.start(["bash", "-c", "echo out1; echo err1 >&2"], { id: 0 }));
                    tryVerify(() => processResults.length === 1);
                    compare(processResults[0].outcome, "success");
                    compare(processResults[0].output.trim(), "out1");
                    compare(processResults[0].error.trim(), "err1");

                    verify(command.start(["true"], { id: 1 }));
                    verify(!command.start(["false"], { id: 2 }));
                    tryVerify(() => processResults.length === 2);
                    compare(processResults[1].outcome, "success");
                    compare(processResults[1].output, "");
                    compare(processResults[1].error, "");

                    verify(command.start(["/missing-star-panel-command"], { id: 3 }));
                    tryVerify(() => processResults.length === 3);
                    compare(processResults[2].outcome, "startFailed");
                    compare(processResults[2].output, "");
                    compare(processResults[2].error, "");

                    command.timeoutMs = 50;
                    verify(command.start(["sleep", "2"], { id: 4 }));
                    tryVerify(() => processResults.length === 4);
                    compare(processResults[3].outcome, "timeout");
                    tryCompare(command, "busy", false);
                }
                function test_edit_cancel_reopen() {
                    editor.openEdit("todo", "slow-A");
                    wait(60);
                    verify(editor.loading);
                    editor.requestClose();
                    editor.openEdit("todo", "B");
                    waitLoad();
                    compare(editor.itemId, "B");
                    compare(field("editTitle").text, "Title B");
                    wait(1600);
                    compare(field("editTitle").text, "Title B");
                }
                function test_edit_save_locks_fields() {
                    editor.openEdit("todo", "B");
                    waitLoad();
                    const title = field("editTitle");
                    title.text = "single-save";
                    editor.save();
                    verify(editor.saving);
                    verify(!title.enabled);
                    editor.save();
                    editor.openEdit("todo", "C");
                    compare(editor.itemId, "B");
                    title.forceActiveFocus();
                    keyClick(Qt.Key_X);
                    compare(title.text, "single-save");
                    editor.requestClose();
                    verify(editor.visible);
                    tryCompare(editor, "saving", false);
                    tryCompare(editor, "visible", false);
                }
                function test_edit_failure_timeout() {
                    editor.openEdit("todo", "B");
                    waitLoad();
                    field("editTitle").text = "FAIL save";
                    editor.save();
                    tryCompare(editor, "saving", false);
                    verify(editor.visible);
                    verify(editor.dirty);
                    compare(field("editTitle").text, "FAIL save");
                    editor.commandTimeoutMs = 70;
                    field("editTitle").text = "TIMEOUT save";
                    editor.save();
                    tryCompare(editor, "saving", false);
                    verify(editor.visible);
                    compare(field("editTitle").text, "TIMEOUT save");
                    verify(panel.lastToast.indexOf("未确认") >= 0);
                }
                function test_edit_mismatched_response() {
                    editor.openEdit("todo", "mismatch");
                    tryCompare(editor, "loading", false);
                    verify(!editor.loaded);
                    verify(editor.loadError.indexOf("ID") >= 0);
                    editor.save();
                    verify(!editor.saving);
                }
                function test_edit_load_errors() {
                    for (const id of ["empty", "invalid", "fail"]) {
                        editor.openEdit("todo", id);
                        tryCompare(editor, "loading", false);
                        verify(!editor.loaded);
                        verify(editor.loadError !== "");
                        editor.save();
                        verify(!editor.saving);
                        editor.requestClose();
                    }
                }
                function test_edit_load_timeout_retry() {
                    editor.commandTimeoutMs = 70;
                    editor.openEdit("todo", "slow-load");
                    tryCompare(editor, "loading", false);
                    verify(!editor.loaded);
                    verify(editor.loadError.indexOf("超时") >= 0);
                    editor.commandTimeoutMs = 15000;
                    editor.startLoad();
                    waitLoad();
                    compare(field("editTitle").text, "Title slow-load");
                }
                function test_clipboard_cancel_does_not_fill_new_session() {
                    editor.openEdit("log", "B");
                    waitLoad();
                    field("editLogContent").forceActiveFocus();
                    keyClick(Qt.Key_V, Qt.ControlModifier);
                    verify(editor.attachmentBusy);
                    editor.dirty = false;
                    editor.requestClose();
                    editor.openEdit("log", "C");
                    waitLoad();
                    wait(400);
                    compare(field("editImages").text, "");
                    compare(editor.itemId, "C");
                }
                function test_capture_success_lock() {
                    const input = field("captureText");
                    input.text = "single-capture";
                    input.forceActiveFocus();
                    input.submit();
                    verify(quickInput.submitting);
                    verify(input.readOnly);
                    input.submit();
                    quickInput.enterCommandMode();
                    quickInput.setTypeIndex(2);
                    panel.setMainTab(1);
                    compare(panel.activeTabIndex, 0);
                    keyClick(Qt.Key_X);
                    compare(input.text, "single-capture");
                    tryCompare(quickInput, "submitting", false);
                    compare(input.text, "");
                }
                function test_capture_failure_and_hidden_timeout() {
                    const input = field("captureText");
                    panel.setMainTab(2);
                    input.text = "FAIL log";
                    field("captureImages").text = "/tmp/existing-user-image.png";
                    input.submit();
                    tryCompare(quickInput, "submitting", false);
                    compare(input.text, "FAIL log");
                    compare(field("captureImages").text, "/tmp/existing-user-image.png");
                    quickInput.commandTimeoutMs = 70;
                    input.text = "TIMEOUT log";
                    input.submit();
                    panel.panelVisible = false;
                    tryCompare(quickInput, "submitting", false);
                    panel.panelVisible = true;
                    compare(input.text, "TIMEOUT log");
                    compare(field("captureImages").text, "/tmp/existing-user-image.png");
                    verify(panel.lastToast.indexOf("未确认") >= 0);
                }
                function test_clipboard_blocks_capture() {
                    panel.setMainTab(2);
                    const input = field("captureText");
                    input.text = "image-capture";
                    input.forceActiveFocus();
                    keyClick(Qt.Key_V, Qt.ControlModifier);
                    verify(quickInput.attachmentBusy);
                    input.submit();
                    verify(!quickInput.submitting);
                    tryCompare(quickInput, "attachmentBusy", false);
                    tryVerify(() => field("captureImages").text.indexOf("runtime-image.png") >= 0);
                    input.submit();
                    tryCompare(quickInput, "submitting", false);
                    compare(input.text, "");
                    compare(field("captureImages").text, "");
                }
                function test_clipboard_blocks_save() {
                    editor.openEdit("log", "B");
                    waitLoad();
                    const input = field("editLogContent");
                    input.forceActiveFocus();
                    keyClick(Qt.Key_V, Qt.ControlModifier);
                    verify(editor.attachmentBusy);
                    editor.save();
                    verify(!editor.saving);
                    tryCompare(editor, "attachmentBusy", false);
                    tryVerify(() => field("editImages").text.indexOf("runtime-image.png") >= 0);
                    editor.save();
                    tryCompare(editor, "saving", false);
                    verify(!editor.visible);
                }
                function test_history_and_range_race() {
                    loader.ideaFilterDays = 7;
                    loader.reload("idea");
                    loader.ideaFilterDays = 30;
                    loader.ideaFilterDays = 0;
                    tryCompare(loader, "loading", false);
                    compare(loader.ideasLoadedDays, 0);
                    compare(loader.ideas[0].id, "historical");
                    ideaList.items = loader.ideas;
                    ideaList.searchText = "Historical";
                    compare(ideaList.filteredItems.length, 1);
                    loader.starcatchPath = "/missing-starcatch-history";
                    loader.reload("idea");
                    tryCompare(loader, "loading", false);
                    verify(loader.ideaError !== "");
                    compare(loader.ideas[0].id, "historical");
                }
                function test_list_errors_keep_data_and_retry_scope() {
                    loader.starcatchPath = cfg.starcatchPath;
                    loader.ideaFilterDays = 0;
                    loader.reload();
                    tryCompare(loader, "loading", false);
                    compare(loader.ideas[0].id, "historical");
                    for (const mode of ["empty", "invalid", "fail"]) {
                        loader.starcatchPath = cfg.homeDir + "/" + mode + "-starcatch";
                        loader.reload("idea");
                        tryCompare(loader, "loading", false);
                        verify(loader.ideaError !== "");
                        compare(loader.ideas[0].id, "historical");
                        loader.activeTabIndex = 1;
                        compare(loader.activeReloadType, "idea");
                        compare(loader.activeError, loader.ideaError);
                    }
                    loader.starcatchPath = cfg.starcatchPath;
                    loader.reload(loader.activeReloadType);
                    tryCompare(loader, "loading", false);
                    compare(loader.ideaError, "");
                }
                function test_range_persistence() {
                    compare(cfg.normalizeIdeaFilterDays(null), 7);
                    compare(cfg.normalizeIdeaFilterDays(100), 7);
                    ideaList.setFilterDays(0);
                    compare(cfg.ideaFilterDays, 0);
                    wait(550);
                    const restored = createTemporaryObject(configComponent, panel);
                    tryCompare(restored, "settingsLoaded", true);
                    compare(restored.ideaFilterDays, 0);
                }
                function test_command_ed_priority_and_open_focus() {
                    ideaList.visible = true;
                    ideaList.items = [
                        { id: "I1", title: "Idea 1", content: "Body 1", tags: [], time: "01-01", source: "x" },
                        { id: "I2", title: "Idea 2", content: "Body 2", tags: [], time: "01-02", source: "x" }
                    ];
                    wait(50);
                    const input = field("captureText");
                    const reloadsBefore = panel.reloads;
                    input.forceActiveFocus();
                    input.text = ":";
                    input.text = ":e";
                    input.submit();
                    compare(panel.reloads, reloadsBefore);
                    compare(panel.editRequests, 1);
                    tryCompare(ideaList.editPopupControl, "loading", false);
                    ideaList.editPopupControl.dirty = false;
                    ideaList.editPopupControl.close();
                    wait(50);

                    input.forceActiveFocus();
                    input.text = ":";
                    input.text = ":d";
                    input.submit();
                    compare(panel.reloads, reloadsBefore);
                    compare(panel.deletedItems.length, 1);
                    compare(panel.deletedItems[0].id, "I1");

                    input.forceActiveFocus();
                    input.text = ":";
                    input.text = ":open";
                    input.submit();
                    wait(50);
                    verify(ideaList.detailPopupControl.visible);
                    verify(!quickInput.inputActive);
                    ideaList.detailPopupControl.close();
                }
                function test_shift_colon_and_dd_target_binding() {
                    ideaList.visible = true;
                    ideaList.items = [
                        { id: "I1", title: "Idea 1", content: "Body 1", tags: [], time: "01-01", source: "x" },
                        { id: "I2", title: "Idea 2", content: "Body 2", tags: [], time: "01-02", source: "x" }
                    ];
                    wait(50);
                    ideaList.focusList();
                    wait(50);
                    keyClick(Qt.Key_D);
                    keyClick(Qt.Key_J);
                    keyClick(Qt.Key_D);
                    compare(panel.deletedItems.length, 0);
                    keyClick(Qt.Key_D);
                    compare(panel.deletedItems.length, 1);
                    compare(panel.deletedItems[0].id, "I2");

                    keyClick(Qt.Key_Colon, Qt.ShiftModifier);
                    wait(50);
                    verify(quickInput.cmdMode);
                    compare(field("captureText").text, ":");
                }
                function test_detail_to_editor_keeps_first_field_focused() {
                    ideaList.visible = true;
                    ideaList.items = [{ id: "I1", title: "新想法", content: "正文", tags: [] }];
                    tryCompare(ideaList, "currentIndex", 0);
                    ideaList.openCurrentItem();
                    const detail = ideaList.detailPopupControl;
                    const edit = ideaList.editPopupControl;
                    tryCompare(detail, "visible", true);
                    detail.requestEdit();
                    tryCompare(edit, "loaded", true);
                    const title = findChild(edit.contentItem, "editIdeaTitle");
                    tryCompare(title, "activeFocus", true);
                    keyClick(Qt.Key_X);
                    verify(title.text.endsWith("x"));
                    verify(edit.dirty);
                    verify(!detail.visible);
                }
                function test_narrow_log_opens_first_hidden_image() {
                    logList.visible = true;
                    logList.width = 248;
                    logList.items = [{ id: "L1", title: "10:15", content: "图片", tags: [], images: ["", "", "", ""] }];
                    tryVerify(() => findChild(logList, "moreImages") !== null);
                    const more = findChild(logList, "moreImages");
                    tryCompare(more, "hiddenCount", 3);
                    verify(more.mapToItem(logList, more.width, 0).x <= logList.width);
                    mouseClick(more);
                    tryCompare(logList.detailPopupControl, "previewImageIndex", 1);
                    logList.detailPopupControl.handleEscape();
                    tryCompare(logList.detailPopupControl, "visible", false);
                    logList.width = panel.width;
                    tryCompare(more, "hiddenCount", 1);
                }
                function test_detail_preview_only_resets_on_escape_and_close() {
                    logList.visible = true;
                    logList.items = [
                        { id: "L2", title: "01-02", content: "Text only", tags: [], images: [], time: "01-02" }
                    ];
                    wait(50);
                    logList.detailPopupControl.openImage(
                        { id: "L1", title: "01-01", content: "With image", tags: [], images: [""], time: "01-01" },
                        0
                    );
                    wait(50);
                    verify(logList.detailPopupControl.visible);
                    verify(logList.detailPopupControl.previewOnly);
                    logList.detailPopupControl.handleEscape();
                    tryCompare(logList.detailPopupControl, "visible", false);
                    compare(logList.detailPopupControl.previewOnly, false);

                    logList.detailPopupControl.type = "log";
                    logList.detailPopupControl.itemData = logList.items[0];
                    logList.detailPopupControl.open();
                    wait(50);
                    verify(logList.detailPopupControl.visible);
                    compare(logList.detailPopupControl.previewOnly, false);
                    verify(logList.detailPopupControl.background.visible);
                }
            }
        }
    }
}
