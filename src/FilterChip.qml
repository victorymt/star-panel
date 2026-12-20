import QtQuick
import QtQuick.Controls

Button {
    id: chip
    required property bool selected
    flat: true
    horizontalPadding: 10
    verticalPadding: 4
    implicitHeight: cfg.compactControlHeight - 2
    Accessible.selected: selected
    contentItem: Text {
        text: chip.text
        color: chip.selected ? theme.blue : chip.hovered ? theme.text : theme.muted
        font.pixelSize: cfg.fontSmall
        font.weight: Font.Medium
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        Behavior on color { ColorAnimation { duration: cfg.feedbackDuration } }
    }
    background: Rectangle {
        radius: height / 2
        color: chip.selected ? theme.selectedFill : chip.hovered || chip.down ? theme.hoverFill : "transparent"
        border.color: chip.visualFocus ? theme.blue : "transparent"
        Behavior on color { ColorAnimation { duration: cfg.feedbackDuration } }
    }
}
