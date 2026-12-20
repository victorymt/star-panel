import QtQuick
import QtQuick.Controls

TextField {
    id: field
    required property Item targetList
    color: theme.text
    font.pixelSize: cfg.fontSmall
    placeholderTextColor: theme.muted
    verticalAlignment: Text.AlignVCenter
    leftPadding: cfg.fontSmall + 23
    rightPadding: text ? cfg.compactControlHeight : 8
    background: FieldSurface {
        focused: field.activeFocus
        hovered: field.hovered
        PanelIcon {
            name: "search"
            size: cfg.fontSmall + 4
            ink: field.activeFocus ? theme.blue : theme.muted
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    KeyNavigation.tab: targetList
    Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Escape) {
            if (text) clear();
            else targetList.forceActiveFocus();
            panel.switchToEnglishIme();
            event.accepted = true;
        } else {
            panel.handleEmacsEdit(field, event);
        }
    }
    IconButton {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: cfg.compactControlHeight
        height: parent.height
        visible: field.text !== ""
        glyph: "close"
        hint: "清空搜索"
        glyphSize: cfg.fontSmall + 3
        focusPolicy: Qt.NoFocus
        onClicked: { field.clear(); field.focus = false; }
    }
}
