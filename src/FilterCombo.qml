import QtQuick
import QtQuick.Controls

ComboBox {
    id: combo
    required property string glyph
    property real menuWidth: width
    textRole: "label"
    ToolTip.text: displayText
    ToolTip.delay: 450
    ToolTip.visible: hovered && !popup.visible && contentItem.truncated
    font.pixelSize: cfg.fontSmall
    leftPadding: cfg.fontSmall + 23
    rightPadding: cfg.fontSmall + 20
    contentItem: Text {
        text: combo.displayText
        color: theme.text
        font: combo.font
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideMiddle
        textFormat: Text.PlainText
    }
    background: FieldSurface {
        focused: combo.visualFocus || combo.down
        hovered: combo.hovered
        PanelIcon {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            name: combo.glyph
            size: cfg.fontSmall + 4
            ink: theme.muted
        }
    }
    indicator: PanelIcon {
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        name: "down"
        ink: theme.muted
        size: cfg.fontSmall + 4
        rotation: combo.popup.visible ? 180 : 0
        Behavior on rotation { NumberAnimation { duration: cfg.feedbackDuration; easing.type: Easing.OutCubic } }
    }
    delegate: ItemDelegate {
        id: option
        required property var modelData
        required property int index
        width: combo.popup.availableWidth
        height: cfg.compactControlHeight
        highlighted: combo.highlightedIndex === index
        ToolTip.visible: (hovered || highlighted) && contentItem.truncated && combo.popup.visible
        ToolTip.text: modelData.label
        ToolTip.delay: 450
        contentItem: Text {
            text: option.modelData.label
            color: combo.currentIndex === option.index ? theme.blue : theme.text
            font.pixelSize: cfg.fontSmall
            font.bold: combo.currentIndex === option.index
            verticalAlignment: Text.AlignVCenter
            textFormat: Text.PlainText
            elide: Text.ElideMiddle
        }
        background: Rectangle {
            radius: 6
            color: option.highlighted ? theme.selectedFill : option.hovered ? theme.hoverFill : "transparent"
        }
    }
    popup: Popup {
        y: combo.height + 4
        width: combo.menuWidth
        implicitHeight: Math.min(contentItem.implicitHeight + padding * 2, 260)
        padding: 4
        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: combo.popup.visible ? combo.delegateModel : null
            currentIndex: combo.highlightedIndex
            highlightRangeMode: ListView.ApplyRange
            highlightMoveDuration: 0
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
        }
        background: Rectangle {
            radius: 10
            color: theme.floating
            border.color: theme.hairline
        }
    }
}
