import QtQuick
import QtQuick.Controls

Rectangle {
    required property ItemDelegate control
    radius: 11
    color: control.highlighted ? theme.selectedFill : control.hovered ? theme.hoverFill : theme.rowFill
    border.color: control.highlighted ? Qt.alpha(theme.blue, control.hovered ? 0.65 : 0.38)
        : control.hovered ? theme.hairline : "transparent"
    Behavior on color { ColorAnimation { duration: cfg.feedbackDuration } }
    Behavior on border.color { ColorAnimation { duration: cfg.feedbackDuration } }

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: theme.blue
        opacity: parent.control.down ? 0.09 : 0
        Behavior on opacity { NumberAnimation { duration: cfg.feedbackDuration / 2 } }
    }
}
