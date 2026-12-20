import QtQuick

Row {
    id: root
    required property bool revealed
    readonly property int buttonSize: Math.max(26, cfg.fontSmall + 12)
    signal editRequested()
    signal copyRequested()

    // 始终预留宽度，指针经过时标题和鼠标命中区域不会移动。
    spacing: 2
    opacity: revealed ? 1 : 0
    enabled: revealed
    Behavior on opacity { NumberAnimation { duration: cfg.feedbackDuration } }

    IconButton {
        width: root.buttonSize
        height: root.buttonSize
        glyph: "edit"
        hint: "编辑"
        ink: theme.blue
        glyphSize: cfg.fontSmall + 4
        onClicked: root.editRequested()
    }
    IconButton {
        width: root.buttonSize
        height: root.buttonSize
        glyph: "copy"
        hint: "复制"
        ink: theme.green
        accent: theme.green
        glyphSize: cfg.fontSmall + 4
        onClicked: root.copyRequested()
    }
}
