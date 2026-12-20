import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

IconButton {
    Layout.preferredWidth: panel.compactLayout ? 32 : cfg.iconButtonSize
    Layout.preferredHeight: cfg.iconButtonSize
    glyphSize: Math.min(22, Math.max(16, cfg.fontBase + 4))
}
