import QtQuick
import QtQuick.Controls

Button {
    id: button
    required property string glyph
    required property string hint
    property int glyphSize: cfg.fontLarge
    property color ink: theme.subtext0
    property color accent: theme.blue
    property bool spinning: false
    implicitWidth: cfg.iconButtonSize
    implicitHeight: cfg.iconButtonSize
    flat: true
    padding: 0
    Accessible.name: hint
    ToolTip.text: hint
    ToolTip.visible: hovered
    ToolTip.delay: 500

    contentItem: PanelIcon {
        name: button.glyph
        size: button.glyphSize
        ink: button.hovered || button.visualFocus || button.spinning ? button.accent : button.ink
        scale: button.down ? 0.87 : 1
        Behavior on ink { ColorAnimation { duration: cfg.feedbackDuration } }
        Behavior on scale { NumberAnimation { duration: cfg.feedbackDuration; easing.type: Easing.OutCubic } }
        RotationAnimation on rotation {
            from: 0
            to: 360
            duration: 900
            loops: Animation.Infinite
            running: button.visible && button.spinning && cfg.openDuration > 0
            onStopped: button.contentItem.rotation = 0
        }
    }
    background: Rectangle {
        radius: 8
        color: Qt.alpha(button.accent, button.down ? 0.2 : button.hovered || button.visualFocus ? 0.1 : 0)
        Behavior on color { ColorAnimation { duration: cfg.feedbackDuration } }
    }
}
