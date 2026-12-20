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
                for (const spec of [{ width: 420, scale: 1, name: "default" },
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
