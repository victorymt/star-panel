import QtQuick
import QtQuick.Controls
import QtQuick.Effects

Popup {
    id: sheet
    property bool showSurface: true
    property real progress: 1
    modal: true
    dim: true
    padding: 16
    x: (parent.width - width) / 2
    y: (parent.height - height) / 2
    opacity: 0.5 + 0.5 * progress
    scale: 0.975 + 0.025 * progress

    // 保持 opened/closed 的焦点和清理时机，详情转编辑时不等待退出动画。
    onAboutToShow: {
        appear.stop();
        if (showSurface && cfg.switchDuration > 0) appear.start();
        else progress = 1;
    }
    onAboutToHide: appear.stop()
    NumberAnimation on progress {
        id: appear
        running: false
        from: 0
        to: 1
        duration: cfg.switchDuration
        easing.type: Easing.OutCubic
    }
    background: Rectangle {
        visible: sheet.showSurface
        radius: 15
        color: theme.floating
        border.color: Qt.alpha(theme.text, 0.17)
        RectangularShadow {
            anchors.fill: parent
            z: -1
            radius: parent.radius
            blur: 24
            offset: Qt.vector2d(0, 5)
            color: Qt.alpha("black", theme.light ? 0.16 : 0.32)
        }
    }
}
