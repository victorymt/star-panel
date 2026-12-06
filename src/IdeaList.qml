import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "ListNavigation.js" as ListNavigation

/// IdeaList — 灵感列表组件
Item {
    id: root

    property var items: []
    property bool loading: false
    readonly property var colors: theme
    property string searchText: ""
    property bool searchActive: searchField.activeFocus
    readonly property int filterDays: cfg.normalizeIdeaFilterDays(cfg.ideaFilterDays)
    property int displayedFilterDays: -1
    readonly property string rangeLabel: rangeName(filterDays)
    readonly property string itemType: "idea"
    readonly property alias detailPopupControl: detailPopup
    readonly property alias editPopupControl: editPopup
    readonly property alias currentIndex: listView.currentIndex

    // vim gg/dd/gt 状态机
    property bool _pendingG: false
    property string _pendingDeleteId: ""

    function resetPendingDelete() {
        root._pendingDeleteId = "";
        dReset.stop();
    }

    onSearchTextChanged: root.resetPendingDelete()

    // 当前高亮项 id —— 用于 model 替换后还原高亮位置
    property string currentItemId: ""
    // 导航时快照的 index —— Qt 在 JS 数组 model 替换时重置 currentIndex，
    // 故 onModelChanged 的 fallback 必须用此快照而非当时的 currentIndex。
    property int lastIndex: 0

    function focusSearch() { searchField.forceActiveFocus(); }
    function focusList() { listView.forceActiveFocus(); }

    function rangeName(days) {
        return days === 0 ? "全部" : "近 " + days + " 天";
    }

    function setFilterDays(days) {
        if (!cfg.settingsLoaded) return;
        var next = cfg.normalizeIdeaFilterDays(days);
        if (cfg.ideaFilterDays === next) return;
        cfg.ideaFilterDays = next;
        cfg.saveSettings();
    }

    function currentItem() {
        var m = listView.model;
        var i = listView.currentIndex;
        return (i >= 0 && i < m.length) ? m[i] : null;
    }

    function openCurrentItem() {
        var item = currentItem();
        if (!item) { panel.showToast("📭 列表为空"); return; }
        detailPopup.type = "idea";
        detailPopup.itemData = item;
        detailPopup.open();
    }

    function editCurrentItem() {
        var item = currentItem();
        if (item && item.id) editPopup.openEdit(root.itemType, item.id);
        else panel.showToast("📭 列表为空");
    }

    function deleteCurrentItem() {
        var item = currentItem();
        var deletedIndex = listView.currentIndex >= 0 ? listView.currentIndex : root.lastIndex;
        if (item && item.id) {
            panel.deleteItem(root.itemType, item.id, function() {
                // The deleted id cannot be restored; keep its pre-delete row as the fallback.
                root.currentItemId = "";
                root.lastIndex = deletedIndex;
            });
        } else {
            panel.showToast("⚠️ 该项没有 id，无法删除");
        }
    }

    function copyCurrentItem() {
        var item = currentItem();
        if (!item) { panel.showToast("📭 列表为空"); return; }
        panel.copyItem(root.itemType, item);
    }

    function moveByRows(delta) {
        if (listView.model.length === 0) return;
        root.resetPendingDelete();
        listView.currentIndex = ListNavigation.moveIndex(
            listView.currentIndex, delta, listView.model.length
        );
        listView.positionViewAtIndex(listView.currentIndex, ListView.Contain);
        root._trackCurrent();
    }

    function movePage(direction, fraction) {
        var rows = ListNavigation.pageRowCount(listView.height, 56, fraction);
        moveByRows(direction * rows);
    }

    function _trackCurrent() {
        var m = listView.model;
        var i = listView.currentIndex;
        if (i >= 0 && i < m.length && m[i]) {
            root.currentItemId = m[i].id || "";
            root.lastIndex = i;
        }
    }

    // gg 第二次 g 的超时（1s 内按第二次 g 才算 gg，对齐 vim 默认 timeoutlen）
    Timer { id: gReset; interval: 1000; onTriggered: root._pendingG = false }
    // dd 第二次 d 的超时（2.5s 内按第二次 d 才算 dd，与 toast 时长对齐）
    Timer { id: dReset; interval: 2500; onTriggered: root._pendingDeleteId = "" }

    // 过滤后的列表（搜索）—— 与 listView.model 同源，供空状态判断使用
    readonly property var filteredItems: {
        var all = items || [];
        if (!searchText.trim()) return all;
        var q = searchText.trim().toLowerCase();
        return all.filter(function(item) {
            return (item.title && item.title.toLowerCase().indexOf(q) >= 0)
                || (item.content && item.content.toLowerCase().indexOf(q) >= 0);
        });
    }

    ColumnLayout {
        id: rangeBar
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 4

        ComboBox {
            id: rangeSelector
            objectName: "ideaRange"
            Layout.fillWidth: true
            Layout.preferredHeight: cfg.compactControlHeight
            enabled: cfg.settingsLoaded
            textRole: "label"
            model: [
                { label: "近 7 天", days: 7 },
                { label: "近 30 天", days: 30 },
                { label: "全部", days: 0 }
            ]
            currentIndex: root.filterDays === 0 ? 2 : root.filterDays === 30 ? 1 : 0
            onActivated: root.setFilterDays(model[index].days)
            font.pixelSize: cfg.fontSmall
            palette.button: colors.surface0
            palette.buttonText: colors.text
            palette.base: colors.base
            palette.text: colors.text
            palette.highlight: colors.surface2
            palette.highlightedText: colors.text
        }

        Text {
            Layout.fillWidth: true
            visible: root.displayedFilterDays >= 0 && root.displayedFilterDays !== root.filterDays
            text: "当前显示：" + root.rangeName(root.displayedFilterDays)
            color: colors.subtext1
            font.pixelSize: cfg.fontSmall
            wrapMode: Text.WordWrap
        }
    }

    // ── 搜索框 ──
    TextField {
        id: searchField
        anchors.top: rangeBar.bottom
        anchors.topMargin: 4
        anchors.left: parent.left
        anchors.right: parent.right
        height: cfg.compactControlHeight
        placeholderText: "搜索灵感 · " + root.rangeName(root.displayedFilterDays >= 0
            ? root.displayedFilterDays : root.filterDays)
        placeholderTextColor: colors ? colors.subtext1 : "#a6adc8"
        color: colors ? colors.text : "#cdd6f4"
        font.pixelSize: cfg.fontSmall
        verticalAlignment: Text.AlignVCenter
        rightPadding: clearBtn.visible ? cfg.compactControlHeight : 6
        background: Rectangle {
            radius: 6
            color: searchField.activeFocus
                ? Qt.rgba(colors.surface1.r, colors.surface1.g, colors.surface1.b, 0.4)
                : Qt.rgba(colors.surface0.r, colors.surface0.g, colors.surface0.b, 0.3)
            border.width: searchField.activeFocus ? 1 : 0
            border.color: searchField.activeFocus
                ? Qt.rgba(colors.blue.r, colors.blue.g, colors.blue.b, 0.3)
                : "transparent"
        }
        onTextChanged: root.searchText = text

        KeyNavigation.tab: listView
            Keys.onPressed: function(event) {
                if (event.key === Qt.Key_Escape) {
                    if (searchField.text !== "") {
                        searchField.text = "";
                    } else {
                        searchField.focus = false;
                        listView.forceActiveFocus();
                    }
                    panel.switchToEnglishIme();
                    event.accepted = true;
                } else if (panel.handleEmacsEdit(searchField, event)) {
                    return;
                }
            }

        Text {
            id: clearBtn
            text: "✕"
            color: colors ? colors.subtext1 : "#a6adc8"
            font.pixelSize: cfg.fontSmall
            width: cfg.compactControlHeight
            height: parent.height
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: searchField.text !== ""
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            MouseArea {
                anchors.fill: parent
                onClicked: { searchField.text = ""; searchField.focus = false; }
            }
        }
    }

    // ── 空状态 ──
    Rectangle {
        anchors.top: searchField.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        visible: !loading && filteredItems.length === 0
        color: "transparent"

        Text {
            anchors.centerIn: parent
            text: {
                if (searchText.trim()) return "没有匹配的结果";
                return root.rangeLabel + "暂无灵感";
            }
            color: colors ? colors.subtext1 : "#a6adc8"
            font.pixelSize: cfg.fontMedium
            horizontalAlignment: Text.AlignHCenter
            lineHeight: 1.6
        }
    }

    // ── 加载状态 ──
    BusyIndicator {
        anchors.centerIn: parent
        visible: loading && items.length === 0
        running: visible
        palette {
            mid: colors ? colors.mauve : "#cba6f7"
        }
    }

    // ── 灵感列表 ──
    ListView {
        id: listView
        anchors.top: searchField.bottom
        anchors.topMargin: 4
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        visible: true
        model: root.filteredItems
        clip: true
        spacing: 4
        focus: true
        currentIndex: 0
        // 保留滚动位置与高亮项：model 替换时按 id 还原 currentIndex，
        // 找不到则保持原位并 clamp，高亮自然落到下一项。
        onModelChanged: {
            var savedY = contentY;
            var targetId = root.currentItemId;
            var oldIndex = root.lastIndex;
            Qt.callLater(function() {
                currentIndex = ListNavigation.restoreIndex(model, targetId, oldIndex);
                if (savedY <= contentHeight - height + spacing)
                    contentY = savedY;
                else
                    contentY = Math.max(0, contentHeight - height);
                positionViewAtIndex(currentIndex, ListView.Contain);
                root._trackCurrent();
            });
        }

        KeyNavigation.tab: searchField
        KeyNavigation.backtab: searchField

        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Escape) {
                if (detailPopup.visible) {
                    detailPopup.handleEscape();
                    event.accepted = true;
                }
            } else if (event.key === Qt.Key_Q && !event.modifiers) {
                // q — vim :q 等价，关弹窗或关面板（Ctrl+G 在 Qt6.11/Wayland 被吞，用 q 替代）
                panel.closeTopOrSelf();
                event.accepted = true;
            } else if (event.key === Qt.Key_H && !event.modifiers) {
                panel.switchTab(-1);
                event.accepted = true;
            } else if (event.key === Qt.Key_L && !event.modifiers) {
                panel.switchTab(1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Colon && !(event.modifiers & ~Qt.ShiftModifier)) {
                // : — vim 进命令模式（交给 QuickInput 处理）
                quickInput.enterCommandMode();
                event.accepted = true;
            } else if (event.key === Qt.Key_J || event.key === Qt.Key_Down
                || (event.modifiers & Qt.ControlModifier && event.key === Qt.Key_N)) {
                root.moveByRows(1);
                event.accepted = true;
            } else if (event.key === Qt.Key_K || event.key === Qt.Key_Up
                       || (event.modifiers & Qt.ControlModifier && event.key === Qt.Key_P)) {
                root.moveByRows(-1);
                event.accepted = true;
            } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_D) {
                root.movePage(1, 0.5);
                event.accepted = true;
            } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_U) {
                root.movePage(-1, 0.5);
                event.accepted = true;
            } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_F) {
                root.movePage(1, 1.0);
                event.accepted = true;
            } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_B) {
                root.movePage(-1, 1.0);
                event.accepted = true;
            } else if (event.key === Qt.Key_G && !(event.modifiers & Qt.ShiftModifier)) {
                if (root._pendingG) {
                    root.resetPendingDelete();
                    currentIndex = 0;
                    positionViewAtIndex(0, ListView.Beginning);
                    root._trackCurrent();
                    root._pendingG = false;
                    gReset.stop();
                } else {
                    root._pendingG = true;
                    gReset.restart();
                }
                event.accepted = true;
            } else if (event.key === Qt.Key_G && (event.modifiers & Qt.ShiftModifier)) {
                if (model.length > 0) {
                    root.resetPendingDelete();
                    currentIndex = model.length - 1;
                    positionViewAtIndex(currentIndex, ListView.End);
                    root._trackCurrent();
                }
                event.accepted = true;
            } else if (event.key === Qt.Key_T) {
                // gt / gT — vim 风格切换 tab（仅在 _pendingG 即第一次 g 之后触发）
                if (root._pendingG) {
                    root._pendingG = false;
                    gReset.stop();
                    panel.switchTab(event.modifiers & Qt.ShiftModifier ? -1 : 1);
                    event.accepted = true;
                }
            } else if (event.key === Qt.Key_O && !event.modifiers) {
                quickInput.focusInput();
                event.accepted = true;
            } else if (event.key === Qt.Key_R && !event.modifiers) {
                panel.reloadData(root.itemType);
                panel.showToast("🔄 刷新当前列表...");
                event.accepted = true;
            } else if (event.key === Qt.Key_R && (event.modifiers & Qt.ShiftModifier)) {
                panel.reloadData();
                panel.showToast("🔄 刷新中...");
                event.accepted = true;
            } else if (event.key === Qt.Key_D && !event.modifiers) {
                var item = root.currentItem();
                var id = item && item.id ? String(item.id) : "";
                if (!item) {
                    root.resetPendingDelete();
                    panel.showToast("📭 列表为空");
                } else if (!id) {
                    root.resetPendingDelete();
                    panel.showToast("⚠️ 该项没有 id，无法删除");
                } else if (root._pendingDeleteId === id) {
                    root.resetPendingDelete();
                    root.deleteCurrentItem();
                } else {
                    root._pendingDeleteId = id;
                    dReset.restart();
                    panel.showToast("再按 d 确认删除");
                }
                event.accepted = true;
            } else if (event.key === Qt.Key_E && !event.modifiers) {
                // e — 编辑当前项（vim 风格）
                root.editCurrentItem();
                event.accepted = true;
            } else if (event.key === Qt.Key_Y && !event.modifiers) {
                // y — 复制当前项到剪切板（vim yank）
                root.copyCurrentItem();
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.openCurrentItem();
                event.accepted = true;
            }
        }

        ScrollBar.vertical: ScrollBar {
            policy: ScrollBar.AsNeeded
        }

        delegate: ItemDelegate {
            id: itemDel
            required property var modelData
            required property int index

            width: ListView.view.width
            implicitHeight: Math.max(52, contentColumn.implicitHeight + 16)
            highlighted: ListView.isCurrentItem

            contentItem: ColumnLayout {
                id: contentColumn
                spacing: 2

                RowLayout {
                    spacing: 4
                    Layout.fillWidth: true

                    Text {
                        text: modelData.title || "(untitled)"
                        color: colors ? colors.text : "#cdd6f4"
                        font.pixelSize: cfg.fontBase
                        font.bold: true
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    EntryQuickActions {
                        revealed: itemDel.hovered
                        editColor: colors ? colors.blue : "#89b4fa"
                        copyColor: colors ? colors.green : "#a6e3a1"
                        hoverColor: colors ? Qt.rgba(colors.surface1.r, colors.surface1.g, colors.surface1.b, 0.55) : "#45475a"
                        iconSize: cfg.fontSmall
                        onEditRequested: {
                            listView.currentIndex = itemDel.index;
                            root._trackCurrent();
                            root.editCurrentItem();
                        }
                        onCopyRequested: {
                            listView.currentIndex = itemDel.index;
                            root._trackCurrent();
                            root.copyCurrentItem();
                        }
                    }
                }

                Text {
                    text: modelData.content || ""
                    color: colors ? colors.subtext0 : "#a6adc8"
                    font.pixelSize: cfg.fontSmall
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    maximumLineCount: 1
                }

                // 标签
                TagList {
                    tags: modelData.tags
                    tagColor: colors ? colors.sapphire : "#74c7ec"
                }
            }

            background: Rectangle {
                radius: 8
                color: itemDel.highlighted
                    ? Qt.rgba(colors.surface2.r, colors.surface2.g, colors.surface2.b, 0.5)
                    : hovered
                        ? Qt.rgba(colors.surface1.r, colors.surface1.g, colors.surface1.b, 0.3)
                        : "transparent"
                border.width: itemDel.highlighted ? 1 : 0
                border.color: Qt.rgba(colors.blue.r, colors.blue.g, colors.blue.b, 0.6)
            }

            onClicked: {
                listView.currentIndex = index;
                root._trackCurrent();
                detailPopup.type = "idea";
                detailPopup.itemData = modelData;
                detailPopup.open();
            }
        }
    }

    DetailPopup {
        id: detailPopup
        onEditRequested: function(itemType, itemId) {
            editPopup.openEdit(itemType, itemId);
        }
    }
    EditPopup { id: editPopup }
}
