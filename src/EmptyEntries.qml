import QtQuick

Item {
    id: empty
    required property string glyph
    required property string message
    required property bool searching
    clip: true

    Column {
        width: Math.max(0, parent.width - 24)
        anchors.centerIn: parent
        spacing: 8
        Rectangle {
            visible: empty.height > 160
            anchors.horizontalCenter: parent.horizontalCenter
            width: cfg.fontXl + 34
            height: width
            radius: width / 2
            color: theme.selectedFill
            PanelIcon {
                anchors.centerIn: parent
                name: empty.searching ? "search" : empty.glyph
                size: cfg.fontXl + 6
                ink: theme.blue
            }
        }
        Text {
            text: empty.message
            width: parent.width
            color: theme.text
            font.pixelSize: cfg.fontMedium
            font.weight: Font.Medium
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: 3
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
        }
        Text {
            visible: empty.height > 130
            text: empty.searching ? "清空搜索或调整筛选条件" : "在下方输入，按 Enter 保存"
            width: parent.width
            color: theme.muted
            font.pixelSize: cfg.fontSmall
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
        }
    }
}
