//@ pragma UseQApplication
import QtQuick
import QtQuick.Controls
import QtTest
import Quickshell
import "src"

ShellRoot {
    Panel {
        id: actual
        TestCase {
            name: "Visual"
            when: true
            onCompletedChanged: {
                if (completed) console.log("RUNTIME_RESULT " + JSON.stringify({
                    passed: qtest_results.passCount, failed: qtest_results.failCount }));
            }
            function test_drawer() {
                const cfg = findChild(actual, "panelConfig");
                const input = findChild(actual, "captureText");
                const backdrop = findChild(actual, "panelBackdrop");
                tryCompare(cfg, "settingsLoaded", true);
                cfg.animationDuration = 450;
                cfg.panelWidth = 900;
                verify(!actual.visible, "resizing a hidden panel must not map the input layer");
                actual.panelVisible = true;
                // Wayland 创建窗口时 contentItem 的宽度可能短暂为 0。
                tryVerify(() => actual.reveal > 0.55 && actual.reveal < 1);
                const opened = actual.reveal;
                const start = backdrop.x;
                actual.panelVisible = false;
                compare(backdrop.x, start);
                tryVerify(() => actual.reveal < opened && actual.reveal > 0);
                const turning = backdrop.x;
                actual.panelVisible = true;
                compare(backdrop.x, turning);
                tryCompare(input, "activeFocus", true);
                actual.currentList().focusSearch();
                tryCompare(actual, "reveal", 1);
                tryVerify(() => actual.contentItem.width > 0);
                compare(backdrop.x, actual.contentItem.width - cfg.panelWidth - cfg.panelMargin);
                wait(60);
                verify(actual.currentList().searchActive, "opening must not steal focus from search");
                actual.switchTab(1);
                actual.switchTab(-1);
                compare(actual.activeTabIndex, 0);
                actual.panelVisible = false;
                tryCompare(actual, "visible", false);
                cfg.animationDuration = 0;
                actual.panelVisible = true;
                compare(actual.reveal, 1);
                actual.panelVisible = false;
                verify(!actual.visible);
            }
            function test_filters() {
                const cfg = findChild(actual, "panelConfig");
                cfg.animationDuration = 0;
                cfg.uiScale = 1.6;
                cfg.panelWidth = 280;
                actual.panelVisible = true;
                actual.setMainTab(0);
                const todos = actual.currentList();
                tryCompare(findChild(actual, "panelLoader"), "loading", false);
                todos.items = Array.from({ length: 18 }, (_, i) => ({
                    id: String(i), title: "待办 " + i, project: "项目" + i,
                    status: "⬜", rawStatus: "Pending", priority: "🟢", due: "-", tags: []
                }));
                const combo = findChild(actual, "todoProject");
                tryCompare(combo, "count", 20);
                cfg.panelWidth = 640;
                tryVerify(() => combo.popup.width > combo.width);
                verify(combo.popup.width + combo.x <= todos.width + 1);
                verify(!combo.contentItem.truncated);
                combo.forceActiveFocus();
                keyClick(Qt.Key_Space);
                tryCompare(combo.popup, "visible", true);
                for (let i = 0; i < 12; ++i) keyClick(Qt.Key_Down);
                compare(combo.highlightedIndex, 12);
                tryVerify(() => combo.popup.contentItem.contentY > 0);
                keyClick(Qt.Key_Return);
                tryCompare(combo.popup, "visible", false);
                compare(todos.filterProject, combo.model[12].value);
                compare(todos.filteredItems.length, 1);
                todos.setProjectFilter("");
                actual.panelVisible = false;
            }
            function test_settings_and_help() {
                const cfg = findChild(actual, "panelConfig");
                const settings = findChild(actual, "panelSettings");
                const help = findChild(actual, "panelHelp");
                cfg.panelWidth = 280;
                cfg.uiScale = 1.6;
                cfg.animationDuration = 100;
                actual.panelVisible = true;
                tryCompare(actual, "reveal", 1);
                settings.open();
                tryCompare(settings, "progress", 1);
                const timing = findChild(settings.contentItem, "animationSetting");
                verify(timing.width <= settings.availableWidth);
                timing.adjust(-1);
                compare(cfg.openDuration, 0);
                compare(cfg.switchDuration, 0);
                compare(cfg.feedbackDuration, 0);
                settings.close();
                actual.openHelp();
                compare(help.progress, 1);
                verify(help.width <= cfg.panelWidth);
                actual.closeTopOrSelf();
                verify(!help.visible);
                settings.open();
                timing.adjust(1);
                compare(cfg.openDuration, 100);
                settings.close();
                actual.panelVisible = false;
                tryCompare(actual, "visible", false);
            }
            function test_layout() {
                const cfg = findChild(actual, "panelConfig");
                const backdrop = findChild(actual, "panelBackdrop");
                const loader = findChild(actual, "panelLoader");
                const ideas = findChild(actual, "panelIdeas");
                tryCompare(cfg, "settingsLoaded", true);
                cfg.animationDuration = 0;
                actual.panelVisible = true;
                actual.setMainTab(1);
                ideas.setFilterDays(0);
                tryCompare(loader, "loading", false);
                for (const spec of [{ width: 900, scale: 1.6, name: "wide" },
                                    { width: 420, scale: 1, name: "default" },
                                    { width: 280, scale: 1.6, name: "narrow" }]) {
                    cfg.panelWidth = spec.width;
                    cfg.uiScale = spec.scale;
                    wait(300);
                    compare(backdrop.width, spec.width);
                    verify(ideas.width <= backdrop.width - 32 + 1);
                    const image = grabImage(backdrop);
                    image.save(Quickshell.env("TEST_SCREENSHOTS") + "/" + spec.name + ".png");
                    ideas.editPopupControl.openEdit("idea", "historical");
                    tryCompare(ideas.editPopupControl, "loading", false);
                    verify(ideas.editPopupControl.width <= backdrop.width);
                    wait(200);
                    const editImage = grabImage(actual.contentItem);
                    editImage.save(Quickshell.env("TEST_SCREENSHOTS") + "/" + spec.name + "-edit.png");
                    ideas.editPopupControl.requestClose();
                    wait(100);
                }
                actual.panelVisible = false;
            }
        }
    }
}
