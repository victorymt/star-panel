import QtQuick
import QtQuick.Layouts

/// TagList — 可复用的标签列表组件
/// 用法: TagList { tags: modelData.tags; tagColor: colors.sapphire }
Flow {
    id: root

    property var tags: []
    property color tagColor: "#74c7ec"

    visible: tags && tags.length > 0
    spacing: 4
    Layout.fillWidth: true
    Layout.minimumWidth: 0
    Layout.topMargin: visible ? 4 : 0

    Repeater {
        model: root.tags
        delegate: Rectangle {
            required property string modelData
            height: tagLabel.implicitHeight + 5
            width: Math.min(root.width, tagLabel.implicitWidth + 14)
            radius: 6
            color: Qt.rgba(root.tagColor.r, root.tagColor.g, root.tagColor.b, 0.15)

            Text {
                id: tagLabel
                text: modelData
                width: Math.max(0, parent.width - 12)
                elide: Text.ElideRight
                textFormat: Text.PlainText
                horizontalAlignment: Text.AlignHCenter
                color: theme.light ? Qt.tint(root.tagColor, Qt.alpha(theme.text, 0.36)) : root.tagColor
                font.pixelSize: cfg.fontTiny
                anchors.centerIn: parent
            }
        }
    }
}
