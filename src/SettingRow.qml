import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

GridLayout {
    id: row
    required property string label
    required property string value
    required property bool canDecrease
    required property bool canIncrease
    signal adjust(int direction)
    Layout.fillWidth: true
    columns: width < cfg.fontSmall * 9 + 106 ? 3 : 4
    columnSpacing: 6
    rowSpacing: 4
    Text {
        text: row.label
        Layout.fillWidth: true
        Layout.columnSpan: row.columns === 3 ? 3 : 1
        color: theme.muted
        font.pixelSize: cfg.fontSmall
    }
    Text {
        text: row.value
        Layout.fillWidth: row.columns === 3
        Layout.preferredWidth: cfg.fontBase * 4
        color: theme.text
        font.pixelSize: cfg.fontBase
        font.weight: Font.Medium
        horizontalAlignment: row.columns === 3 ? Text.AlignLeft : Text.AlignHCenter
    }
    SettingButton {
        text: "−"
        enabled: row.canDecrease
        Accessible.name: "减小" + row.label
        onClicked: row.adjust(-1)
    }
    SettingButton {
        text: "+"
        enabled: row.canIncrease
        Accessible.name: "增大" + row.label
        onClicked: row.adjust(1)
    }
}
