import QtQuick
import Quickshell
import Quickshell.Io

/// Colors — 主题色单例
/// Matugen 自动 / Catppuccin 预设（Mocha / Latte / Frappé / Macchiato）
Item {
    id: root

    required property Config config
    readonly property string selection: config.settingsLoaded ? config.themeName : "mocha"
    readonly property bool automatic: !Object.prototype.hasOwnProperty.call(palettes, selection)
    property var wallpaper: null
    readonly property var palette: automatic ? (wallpaper ?? palettes.mocha) : palettes[selection]
    property var previous: null
    property real progress: 1

    // ── 22 色属性（默认 Catppuccin Mocha） ──
    readonly property color base: shade("base")
    readonly property color mantle: shade("mantle")
    readonly property color crust: shade("crust")
    readonly property color text: shade("text")
    readonly property color subtext0: shade("subtext0")
    readonly property color subtext1: shade("subtext1")
    readonly property color surface0: shade("surface0")
    readonly property color surface1: shade("surface1")
    readonly property color surface2: shade("surface2")
    readonly property color overlay0: shade("overlay0")
    readonly property color overlay1: shade("overlay1")
    readonly property color overlay2: shade("overlay2")
    readonly property color blue: shade("blue")
    readonly property color sapphire: shade("sapphire")
    readonly property color peach: shade("peach")
    readonly property color green: shade("green")
    readonly property color red: shade("red")
    readonly property color mauve: shade("mauve")
    readonly property color pink: shade("pink")
    readonly property color yellow: shade("yellow")
    readonly property color maroon: shade("maroon")
    readonly property color teal: shade("teal")

    // 取色方案中相邻 surface 色可能非常接近，用文字色的透明度表达层级。
    readonly property bool light: base.hslLightness > 0.5
    readonly property color hairline: Qt.alpha(text, light ? 0.16 : 0.11)
    readonly property color fieldFill: light ? Qt.alpha("white", 0.60) : Qt.alpha(text, 0.055)
    readonly property color rowFill: light ? Qt.alpha("white", 0.46) : Qt.alpha(text, 0.035)
    readonly property color hoverFill: Qt.alpha(text, 0.09)
    readonly property color selectedFill: Qt.alpha(blue, light ? 0.10 : 0.13)
    readonly property color floating: Qt.tint(base, Qt.alpha(light ? "white" : text, light ? 0.8 : 0.055))
    readonly property color muted: Qt.tint(text, Qt.alpha(base, light ? 0.19 : 0.30))

    // ── Catppuccin 预设调色板 ──
    readonly property var palettes: ({
        "mocha": {
            base: "#1e1e2e", mantle: "#181825", crust: "#11111b",
            text: "#cdd6f4", subtext0: "#a6adc8", subtext1: "#bac2de",
            surface0: "#313244", surface1: "#45475a", surface2: "#585b70",
            overlay0: "#6c7086", overlay1: "#7f849c", overlay2: "#9399b2",
            blue: "#89b4fa", sapphire: "#74c7ec", peach: "#fab387",
            green: "#a6e3a1", red: "#f38ba8", mauve: "#cba6f7",
            pink: "#f5c2e7", yellow: "#f9e2af", maroon: "#eba0ac", teal: "#94e2d5"
        },
        "latte": {
            base: "#eff1f5", mantle: "#e6e9ef", crust: "#dce0e8",
            text: "#4c4f69", subtext0: "#6c6f85", subtext1: "#5c5f77",
            surface0: "#ccd0da", surface1: "#bcc0cc", surface2: "#acb0be",
            overlay0: "#9ca0b0", overlay1: "#8c8fa1", overlay2: "#7c7f93",
            blue: "#1e66f5", sapphire: "#209fb5", peach: "#fe640b",
            green: "#40a02b", red: "#d20f39", mauve: "#8839ef",
            pink: "#ea76cb", yellow: "#df8e1d", maroon: "#e64553", teal: "#179299"
        },
        "frappe": {
            base: "#303446", mantle: "#292c3c", crust: "#232634",
            text: "#c6d0f5", subtext0: "#a5adce", subtext1: "#b5bfe2",
            surface0: "#414559", surface1: "#51576d", surface2: "#626880",
            overlay0: "#737994", overlay1: "#838ba7", overlay2: "#949cbb",
            blue: "#8caaee", sapphire: "#85c1dc", peach: "#ef9f76",
            green: "#a6d189", red: "#e78284", mauve: "#ca9ee6",
            pink: "#f4b8e4", yellow: "#e5c890", maroon: "#ea999c", teal: "#81c8be"
        },
        "macchiato": {
            base: "#24273a", mantle: "#1e2030", crust: "#181926",
            text: "#cad3f5", subtext0: "#a5adcb", subtext1: "#b8c0e0",
            surface0: "#363a4f", surface1: "#494d64", surface2: "#5b6078",
            overlay0: "#6e738d", overlay1: "#8087a2", overlay2: "#939ab7",
            blue: "#8aadf4", sapphire: "#7dc4e4", peach: "#f5a97f",
            green: "#a6da95", red: "#ed8796", mauve: "#c6a0f6",
            pink: "#f5bde6", yellow: "#eed49f", maroon: "#ee99a0", teal: "#8bd5ca"
        }
    })

    function shade(key) {
        if (progress >= 1 || !previous) return palette[key];
        return Qt.tint(previous[key], Qt.alpha(palette[key], progress));
    }

    // 只在同为深色或同为浅色的两张壁纸间过渡，避免文字和底色在中途重合。
    function acceptTheme(text) {
        if (!automatic) return;
        let values;
        try { values = JSON.parse(text); } catch (_) { return; }
        if (!values || typeof values !== "object" || Array.isArray(values)) return;
        const next = Object.assign({}, palettes.mocha);
        let found = false;
        for (const key of Object.keys(next)) {
            if (values[key] === undefined) continue;
            if (typeof values[key] !== "string" || !/^#(?:[0-9a-f]{3}|[0-9a-f]{6}|[0-9a-f]{8})$/i.test(values[key])) return;
            next[key] = values[key];
            found = true;
        }
        if (!found || JSON.stringify(next) === JSON.stringify(wallpaper)) return;
        transition.stop();
        const animate = wallpaper && config.switchDuration > 0 && (Qt.alpha(next.base, 1).hslLightness > 0.5) === light;
        if (animate) {
            const start = {};
            for (const key of Object.keys(next)) start[key] = root[key].toString();
            previous = start;
            progress = 0;
        } else {
            progress = 1;
        }
        wallpaper = next;
        if (animate) transition.start();
    }

    NumberAnimation on progress {
        id: transition
        running: false
        to: 1
        duration: root.config.switchDuration
        easing.type: Easing.OutCubic
    }

    onSelectionChanged: {
        missing = false;
        settle.stop();
        transition.stop();
        progress = 1;
    }

    // 仅在主文件缺失时读旧配置。损坏或正在写入的 JSON 保留上次的完整配色。
    property bool missing: false
    FileView {
        id: primary
        path: root.automatic ? root.config.settingsDir + "/theme.json" : ""
        watchChanges: root.automatic
        printErrors: false
        onFileChanged: settle.restart()
        onLoaded: {
            if (!root.automatic) return;
            root.missing = false;
            root.acceptTheme(text());
        }
        onLoadFailed: if (root.automatic) root.missing = true
    }
    FileView {
        id: legacy
        path: root.automatic && root.missing ? root.config.homeDir + "/.config/hypr/scripts/quickshell/qs_colors.json" : ""
        watchChanges: path !== ""
        printErrors: false
        onFileChanged: reload()
        onLoaded: if (root.missing) root.acceptTheme(text())
    }
    Timer {
        id: settle
        interval: 35
        onTriggered: if (root.automatic) primary.reload()
    }
    // FileView 无法监听尚未创建的父目录。仅在缺文件时尝试重新挂载。
    Timer {
        interval: 3000
        running: root.automatic && root.missing
        repeat: true
        onTriggered: {
            primary.reload();
            if (!legacy.loaded) legacy.reload();
        }
    }
}
