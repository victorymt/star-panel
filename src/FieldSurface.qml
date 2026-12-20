import QtQuick

Rectangle {
    property bool focused: false
    property bool hovered: false
    radius: 9
    color: focused ? Qt.tint(theme.floating, Qt.alpha(theme.blue, 0.045))
        : hovered ? theme.hoverFill : theme.fieldFill
    border.color: focused ? Qt.alpha(theme.blue, 0.72) : theme.hairline
    Behavior on color { ColorAnimation { duration: cfg.feedbackDuration } }
    Behavior on border.color { ColorAnimation { duration: cfg.feedbackDuration } }
}
