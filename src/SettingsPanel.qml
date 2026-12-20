import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

PanelPopup {
    id: root
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    implicitWidth: Math.min(parent ? parent.width * 0.94 : 320, 240 + cfg.fontSmall * 9)
    implicitHeight: Math.min(settingsColumn.implicitHeight + padding * 2,
                             parent ? parent.height * 0.8 : 600)
    onOpened: contentItem.forceActiveFocus()
    onClosed: panel.focusCurrentList()

    contentItem: ScrollView {
        id: settingsScroll
        contentWidth: availableWidth
        clip: true
        Keys.onEscapePressed: root.close()

        ColumnLayout {
            id: settingsColumn
            spacing: 12
            width: settingsScroll.availableWidth
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "设置"
                    Layout.fillWidth: true
                    color: theme.text
                    font.pixelSize: cfg.fontXl
                    font.bold: true
                }
                IconButton { glyph: "close"; hint: "关闭"; onClicked: root.close() }
            }
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "主题"
                    color: theme.muted
                    font.pixelSize: cfg.fontSmall
                    Layout.fillWidth: true
                }
                Row {
                    spacing: 4
                    Repeater {
                        model: ["blue", "green", "peach", "base", "text"]
                        Rectangle {
                            required property string modelData
                            width: cfg.fontSmall
                            height: width
                            radius: width / 2
                            color: theme[modelData]
                            border.color: theme.hairline
                        }
                    }
                }
            }
            FilterCombo {
                id: themeCombo
                glyph: "star"
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.preferredHeight: cfg.controlHeight
                model: [
                    { name: "", label: "跟随壁纸" },
                    { name: "mocha", label: "Mocha" },
                    { name: "frappe", label: "Frappé" },
                    { name: "macchiato", label: "Macchiato" },
                    { name: "latte", label: "Latte" }
                ]
                currentIndex: Math.max(0, model.findIndex(preset => preset.name === cfg.themeName))
                onActivated: function(index) {
                    cfg.themeName = model[index].name;
                    cfg.saveSettings();
                }
            }
            SettingRow {
                label: "面板宽度"
                value: cfg.panelWidth + " px"
                canDecrease: cfg.panelWidth > 280
                canIncrease: cfg.panelWidth < 900
                onAdjust: function(direction) {
                    cfg.panelWidth = Math.max(280, Math.min(900, cfg.panelWidth + 20 * direction));
                    cfg.saveSettings();
                }
            }
            SettingRow {
                label: "界面缩放"
                value: Math.round(cfg.uiScale * 100) + "%"
                canDecrease: cfg.uiScale > 0.8
                canIncrease: cfg.uiScale < 1.6
                onAdjust: function(direction) {
                    cfg.uiScale = cfg.normalizeUiScale(cfg.uiScale + 0.05 * direction);
                    cfg.saveSettings();
                }
            }
            SettingRow {
                objectName: "animationSetting"
                label: "展开时长"
                value: cfg.openDuration > 0 ? cfg.openDuration + " ms" : "0 ms"
                canDecrease: cfg.openDuration > 0
                canIncrease: cfg.openDuration < 600
                onAdjust: function(direction) {
                    const next = cfg.openDuration + 20 * direction;
                    cfg.animationDuration = next < 100 ? (direction < 0 ? 0 : 100) : Math.min(600, next);
                    cfg.saveSettings();
                }
            }
            Text {
                text: "其他动效随展开时长调整，调到 0 可关闭动效。"
                color: theme.muted
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                font.pixelSize: cfg.fontTiny
            }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: theme.hairline }
            Button {
                id: reset
                text: "恢复默认"
                flat: true
                Layout.fillWidth: true
                Layout.preferredHeight: cfg.controlHeight
                onClicked: {
                    cfg.panelWidth = cfg.defaultPanelWidth;
                    cfg.animationDuration = 280;
                    cfg.uiScale = cfg.defaultUiScale;
                    cfg.themeName = "";
                    cfg.todoFilter = "Pending";
                    cfg.todoProjectFilter = "";
                    cfg.logFilterDays = 3;
                    cfg.ideaFilterDays = 7;
                    cfg.saveSettings();
                }
                contentItem: Text {
                    text: reset.text
                    color: theme.blue
                    font.pixelSize: cfg.fontSmall
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                background: FieldSurface {
                    focused: reset.visualFocus || reset.down
                    hovered: reset.hovered
                }
            }
            Text {
                text: "修改即时生效 · 自动保存"
                color: theme.muted
                font.pixelSize: cfg.fontTiny
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
}
