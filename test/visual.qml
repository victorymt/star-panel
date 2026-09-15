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
