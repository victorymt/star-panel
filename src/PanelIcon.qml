import QtQuick
import QtQuick.Shapes

// 统一在 24 × 24 坐标系内绘制，避免不同字体和 Emoji 改变按钮基线。
Item {
    id: icon
    required property string name
    property color ink: theme.text
    property int size: cfg.fontLarge
    implicitWidth: size
    implicitHeight: size

    Shape {
        anchors.centerIn: parent
        width: 24
        height: 24
        scale: icon.size / 24
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 1.85
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            strokeColor: icon.ink
            fillColor: icon.name === "star" ? icon.ink : "transparent"
            PathSvg {
                path: {
                    switch (icon.name) {
                    case "star": return "M10 3 Q11 12 19 13 Q11 14 10 22 Q9 14 1 13 Q9 12 10 3 Z M19 1 V7 M16 4 H22"
                    case "todo": return "M4 5 H14 M19 11 V18 Q19 21 16 21 H6 Q3 21 3 18 V7 Q3 5 5 5 M8 11 L12 15 L22 4"
                    case "idea": return "M9 17 C9 14 5 14 5 9 A7 7 0 1 1 19 9 C19 14 15 14 15 17 Z M10 21 H14 M9 9 Q9 6 12 6"
                    case "log": return "M6 3 H19 V21 H6 Q4 21 4 19 V5 Q4 3 6 3 Z M4 17 H19 M8 7 H15 M8 11 H12"
                    case "refresh": return "M20 4 V10 H14 M20 10 A8.5 8.5 0 1 0 20 15"
                    case "settings": return "M10 2 H14 L15 5 L17 6 L20 5 L22 9 L20 11 V13 L22 15 L20 19 L17 18 L15 19 L14 22 H10 L9 19 L7 18 L4 19 L2 15 L4 13 V11 L2 9 L4 5 L7 6 L9 5 Z M15.5 12 A3.5 3.5 0 1 1 8.5 12 A3.5 3.5 0 1 1 15.5 12 Z"
                    case "help": return "M22 12 A10 10 0 1 1 2 12 A10 10 0 1 1 22 12 M9 9 C9 5 15.5 5 15.5 9 C15.5 11.5 12 11.5 12 14 M12 17 V17.2"
                    case "close": return "M5 5 L19 19 M19 5 L5 19"
                    case "search": return "M17 10 A7 7 0 1 1 3 10 A7 7 0 1 1 17 10 M15 15 L21 21"
                    case "folder": return "M2 6 Q2 4 4 4 H9 L12 7 H20 Q22 7 22 9 V18 Q22 20 20 20 H4 Q2 20 2 18 Z M2 10 H22"
                    case "calendar": return "M5 5 H19 Q21 5 21 7 V18 Q21 21 18 21 H6 Q3 21 3 18 V7 Q3 5 5 5 Z M3 10 H21 M8 3 V7 M16 3 V7"
                    case "down": return "M6 9 L12 15 L18 9"
                    case "edit": return "M4 16 L17 3 Q18 2 19 3 L21 5 Q22 6 21 7 L8 20 L3 21 Z M15 5 L19 9"
                    case "copy": return "M8 10 Q8 8 10 8 H19 Q21 8 21 10 V19 Q21 21 19 21 H10 Q8 21 8 19 Z M15 5 V4 Q15 3 14 3 H5 Q3 3 3 5 V14 Q3 15 5 15"
                    case "attach": return "M20 11 L12 19 A6 6 0 0 1 3.5 10.5 L12 2 A4 4 0 0 1 17.7 7.7 L9 16.4 A2 2 0 0 1 6.2 13.6 L14 5.8"
                    default: return ""
                    }
                }
            }
        }
    }
}
