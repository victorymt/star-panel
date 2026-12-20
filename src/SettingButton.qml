import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Button {
    flat: true
    implicitWidth: cfg.iconButtonSize
    implicitHeight: cfg.iconButtonSize
    contentItem: Text {
        text: parent.text
        color: parent.enabled ? theme.text : theme.muted
        opacity: parent.enabled ? 1 : 0.5
        font.pixelSize: cfg.fontLarge
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    background: FieldSurface {
        focused: parent.visualFocus || parent.down
        hovered: parent.hovered
    }
}
