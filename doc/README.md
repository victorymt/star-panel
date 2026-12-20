# star-panel ⭐ 完整文档

> _Starcatch 的 Quickshell 负一屏组件 — 在 Hyprland 上优雅地捕获星光 ✨_

---

## 目录

1. [项目概览](#1-项目概览)
2. [架构设计](#2-架构设计)
3. [安装与配置](#3-安装与配置)
4. [使用指南](#4-使用指南)
5. [组件说明](#5-组件说明)
6. [Hyprland 集成](#6-hyprland-集成)
7. [开发指南](#7-开发指南)
8. [故障排查](#8-故障排查)

---

## 1. 项目概览

**star-panel** 是一个基于 [Quickshell](https://github.com/Quickshell/Quickshell) (QML/ Qt6) 的浮动面板组件，
与 [Starcatch](https://github.com/your/starcatch) 数据引擎配合，在 Hyprland 上实现「负一屏」体验。

| 属性 | 值 |
|------|-----|
| 项目名 | `star-panel`（星面板） |
| 路径 | `/data/project/star-panel` |
| QS 配置名 | `star-panel` |
| 技术栈 | QML + Qt6 + Quickshell + WlrLayershell |
| 后端 | Starcatch CLI (Rust) |
| 窗口类型 | `PanelWindow` + `WlrLayer.Top` |
| 定位 | 右侧全高浮动（`Top \| Bottom \| Right` anchored） |

### 设计理念

```
轻按 Super+I → 右侧滑出 → 一目了然 → 快速捕获 → 滑走关闭
     ↑                              ↓
    Starcatch DB ←─── CLI Pipe ─────┘
```

---

## 2. 架构设计

```
ShellRoot (shell.qml)
 └── PanelWindow (Panel.qml)  ←── WlrLayer.Top 覆盖层
      ├── Colors (Colors.qml)  ←── Matugen 主题色
      ├── IpcHandler           ←── IPC 控制 (toggle/show/hide)
      ├── ReloadCoordinator     ←── 并行刷新、超时、排队和 JSON 映射
      ├── EntryInput            ←── 日志输入解析和图片路径规范化
      ├── EditorKeys            ←── Emacs 文本编辑快捷键变换
      ├── EntryMapper           ←── Starcatch JSON 解析和条目映射
      ├── ProcessGuard          ←── 异步进程超时和取消
      ├── ListNavigation        ←── 列表索引、分页和高亮恢复
      ├── Rectangle (背景面板)  ←── 半透明浮动卡片
      │    ├── Header        ⭐ 星捕 + 加载状态 + ↻ 刷新 + ⚙ 设置 + ? 帮助 + ✕ 关闭
      │    ├── TabBar        📋待办 │ 💭灵感 │ 📓日志
      │    ├── StackLayout   ─── 内容区 ───
      │    │    ├── TodoList   📋 待办列表
      │    │    ├── IdeaList   💭 灵感列表
      │    │    └── LogList    📓 日志列表
      │    └── QuickInput    🚿 底部快速输入栏
      ├── MouseArea           ←── 点击外部关闭
      └── Shortcut (Escape)   ←── 快捷键关闭
```

### 数据流

```
STARCATCH CLI                         PANEL (QML)
┌─────────────────┐     JSON (--json)  ┌──────────────────────┐
│ starcatch --json│──── Process ────→ │ ReloadCoordinator    │
│ todo list --all │                   │ → todos: [...]       │
├─────────────────┤                   ├──────────────────────┤
│ starcatch --json│──── Process ────→ │ ReloadCoordinator    │
│ idea list -d 7  │                   │ → ideas: [...]       │
├─────────────────┤                   ├──────────────────────┤
│ starcatch --json│──── Process ────→ │ ReloadCoordinator    │
│ log list -d N   │                   │ → logs: [...]        │
│ log list --all  │                   │ → logs: [...]        │
├─────────────────┤                   ├──────────────────────┤
│ starcatch pipe  │←─── Process ───── │ QuickInput           │
│ todo/idea/log   │   "printf ... |"  │ Enter 提交            │
└─────────────────┘                   └──────────────────────┘
```

---

## 3. 安装与配置

### 3.1 前置依赖

```bash
# Arch Linux
sudo pacman -S quickshell qt6-declarative qt6-shadertools wl-clipboard

# 需要 starcatch CLI 已安装
which starcatch  # 确认可用
starcatch log add --help | grep -- --image  # 日志图片需要新版 CLI
```

### 3.2 项目结构

```
~/.config/quickshell/star-panel/  (软链接 → /data/project/star-panel/)
├── shell.qml          ←── Quickshell 入口（ShellRoot）
└── src/               ←── 组件目录
    ├── Panel.qml          主面板窗口
    ├── ReloadCoordinator.qml 刷新协调器（并行加载/超时/排队/映射）
    ├── EntryInput.js      日志输入解析和图片路径规范化
    ├── EditorKeys.js      Emacs 文本编辑快捷键变换
    ├── EntryMapper.js     Starcatch JSON 解析和条目映射
    ├── ProcessGuard.qml   异步进程超时和取消
    ├── ListNavigation.js  列表索引、分页和高亮恢复
    ├── TodoList.qml       待办列表
    ├── IdeaList.qml       灵感列表
    ├── LogList.qml        日志列表
    ├── QuickInput.qml     快速输入
    ├── DetailPopup.qml    可滚动详情弹窗（查看/复制/编辑/删除）
    ├── EditPopup.qml      可滚动编辑表单
    ├── EntryQuickActions.qml  条目悬停快捷操作
    ├── TagList.qml        标签显示组件
    ├── SettingsPanel.qml  设置面板（主题/宽度/界面缩放）
    ├── Colors.qml         主题色（Matugen / Catppuccin 预设）
    └── Config.qml         配置 + 持久化
```

所有组件通过软链接部署到 `~/.config/quickshell/star-panel/`，
使得 `quickshell -c star-panel` 可直接找到入口。

### 3.3 主题色配置

star-panel 自动读取 `~/.config/hypr/scripts/quickshell/qs_colors.json`，
实现 Matugen 动态主题。Colors.qml 每 3 秒轮询一次文件变化。

文件格式 (Catppuccin Mocha 风格):
```json
{
  "base": "#1e1e2e",
  "mantle": "#181825",
  "crust": "#11111b",
  "text": "#cdd6f4",
  "surface0": "#313244",
  "surface1": "#45475a",
  "blue": "#89b4fa",
  "red": "#f38ba8",
  "green": "#a6e3a1",
  ...
}
```

---

## 4. 使用指南

### 4.1 启动

```bash
# 前台启动（调试用）
quickshell -c star-panel -v

# 后台守护进程（生产用）
quickshell -c star-panel --daemonize
```

### 4.2 IPC 控制

```bash
# 切换显隐
qs -c star-panel ipc call panel toggle

# 显示
qs -c star-panel ipc call panel show

# 隐藏
qs -c star-panel ipc call panel hide
```

### 4.3 快捷键

#### 全局（面板可见时）

| 操作 | 触发 | 说明 |
|------|------|------|
| 切换显隐 | IPC `panel toggle` / Super+I | 由 Hyprland 绑定 |
| 关弹窗/关面板 | `Esc` / `Ctrl+Q` | 优先级：help/settings → edit/detail popup → 面板；输入框/搜索框聚焦时让它们自己处理 Esc |
| 列表中关弹窗/关面板 | `q` | vim `:q` 等价（无修饰键）；Ctrl+G 在 Qt6.11/Wayland 被吞为 BEL，故用 q 替代 |
| 切到待办/灵感/日志 | `Ctrl+1` / `Ctrl+2` / `Ctrl+3` | 直达指定 tab |
| 下一个/上一个 tab | `Ctrl+Tab` / `Ctrl+Shift+Tab` | 循环切换 |
| 聚焦搜索框 | `/` | 当前 tab 的搜索框 |
| 刷新数据 | `Ctrl+R` | 重新拉取三类数据 |
| 打开/关闭设置 | `Ctrl+,` | 切换设置弹窗 |

#### 列表 · vim normal mode（列表聚焦时）

| 操作 | 触发 | 说明 |
|------|------|------|
| 下移 / 上移 | `j` / `k` （或 ↑↓ / Ctrl+N/P） | vim 风格导航 |
| 上一个 / 下一个 tab | `h` / `l` | vim 风格左右切 tab |
| 跳到顶部 / 底部 | `gg` / `G` | gg 需 1s 内按两次 g |
| 半页上 / 下 | `Ctrl+U` / `Ctrl+D` | vim 风格半页滚动 |
| 整页上 / 下 | `Ctrl+B` / `Ctrl+F` | vim 风格整页滚动 |
| 下一个 / 上一个 tab | `gt` / `gT` | vim 风格切 tab |
| 刷新当前 / 全部 | `r` / `R` | 当前列表或三类数据 |
| 聚焦快速输入 | `o` | "open new line" → insert mode |
| 进命令模式 | `:` | vim 风格，交给 QuickInput 处理 |
| 关弹窗/关面板 | `q` | vim `:q` 等价 |
| 删除当前项 | `dd` | 2.5s 内按两次 d 确认 |
| 编辑当前项 | `e` | 打开编辑弹窗；详情弹窗内同样可用 |
| 复制当前项 | `y` | 复制到剪切板（灵感：标题+内容；日志：正文；待办：标题+描述）；详情弹窗内同样可用 |
| 查看详情 | `Enter` | 打开详情弹窗 |
| 切 Todo 过滤器 | `1` / `2` / `3` | Pending / Done / Archived（仅 TodoList） |
| Todo 状态操作 | `Space` / `a` | 完成/恢复当前 Todo；归档当前 Todo |
| 关详情弹窗 | `Esc` | 焦点在列表时的兜底 |

#### 搜索与文本编辑 · emacs

| 操作 | 触发 | 说明 |
|------|------|------|
| 清空搜索 / 失焦 | `Esc` | 搜索框有内容时清空，无内容时焦点回列表；再按 Esc 关面板 |
| 行首 / 行尾 | `Ctrl+A` / `Ctrl+E` | 搜索、快速输入、编辑弹窗可用 |
| 左移 / 右移 | `Ctrl+B` / `Ctrl+F` | 搜索、快速输入、编辑弹窗可用 |
| 删到行尾 / 清空 | `Ctrl+K` / `Ctrl+U` | 搜索、快速输入、编辑弹窗可用 |

#### 快速输入 · 模式徽章

底部输入栏左侧显示当前模式：`▸ NORMAL`（焦点在列表）/ `✎ INSERT`（输入中）/ `⌨ CMD`（命令模式）。

| 操作 | 触发 | 说明 |
|------|------|------|
| 切换类型 | `Tab` / `Shift+Tab` | 📋待办 → 💭灵感 → 📓日志 正/反向循环 |
| 进入命令模式 | `:` | 输入以 `:` 开头自动进入；支持模糊匹配（`:a` → `:idea`） |
| 切换命令候选 | `Tab` / `Shift+Tab` | 命令模式下正/反向循环候选 |
| 上下选命令 | `↑` / `↓` | 命令模式下移动选中 |
| 执行命令 | `Enter` | 执行选中候选；带参数忽略（`:s todo` 等价 `:s`） |
| 退出输入 | `Esc` | 普通输入保留草稿，命令模式清除命令；焦点回列表，再次聚焦可继续普通输入 |
| 文本编辑 | `Ctrl+A/E/B/F/K/U` | 同上面的 emacs 输入编辑 |
| 粘贴日志图片 | `Ctrl+V` / `Shift+Insert` | 日志输入或编辑时从剪贴板添加图片；普通文本正常粘贴 |

#### 命令模式命令

| 命令 | 作用 |
|------|------|
| `:q` | 关闭面板 |
| `:r` / `:reload` | 刷新数据 |
| `:s` | 打开 / 关闭设置面板 |
| `:todo` / `:idea` / `:log` | 切换输入类型 |
| `:open` | 查看当前项 |
| `:e` / `:edit` | 编辑当前项 |
| `:d` / `:delete` | 请求删除当前项；需对同一类型、同一 ID 再次执行才能确认 |
| `:y` / `:copy` / `:yank` | 复制当前项到剪切板 |
| `:done` / `:archive` / `:reopen` | 当前待办状态操作 |
| `:help` | 显示帮助弹窗 |

#### Todo 过滤器（TodoList 聚焦时）

| 操作 | 触发 | 说明 |
|------|------|------|
| 切到待办/已完成/已归档 | `1` / `2` / `3` | 与 Ctrl+1/2/3 切 tab 不冲突（那个带 Ctrl） |
| 完成/恢复当前项 | `Space` | Pending → Done；Done/Archived → Pending |
| 归档当前项 | `a` | 非 Archived 当前项归档 |
| 点击 chips | 鼠标点击 | 也可切换过滤器 |

#### Todo 项目筛选

待办列表顶部的项目 ComboBox 会从本次加载的全部 Todo 中动态生成项目选项。下拉框固定
包含 **全部项目** 与 **未分类**，其余选项为去重后的项目名；项目名过长时仅在控件中
省略显示，下拉列表仍可用键盘导航。未填写项目、项目字段缺失或值为 `null` 的待办均归入
“未分类”。

项目筛选与状态 chips、关键词搜索按“同时满足”组合：例如选择某项目后切到“已完成”，
只显示该项目下已完成且匹配搜索词的待办。切换状态或重新加载数据不会主动清除选择；如果
保存的项目已不在最新数据中，则回退到“全部项目”。切换项目只在内存中的已加载列表上
过滤，不会重复调用 Starcatch CLI。

### 4.4 交互说明

- **刷新按钮** (↻)：重新拉取 Starcatch 数据
- **加载状态**：待办、灵感和日志独立显示加载进度；刷新期间保留已有列表，失败后可点击重试
- **关闭按钮** (✕)：关闭面板
- **点击外部**：点击面板右侧空白区域关闭
- **Tab 切换**：在待办/灵感/日志之间切换
- **条目操作**：单击条目查看详情；悬停条目可直接编辑或复制
- **详情与编辑**：长内容在主体区域滚动，标题和底部操作栏保持可见
- **快速输入**：在底部输入框输入内容，Enter 提交到 Starcatch；主面板切换 tab 时会同步提交类型，底部按 Tab 或点击类型按钮也会反向切换主面板
  - 按 Esc 返回列表时保留未提交草稿，再次聚焦可继续输入
  - 点击类型按钮可在 `📋待办 → 💭灵感 → 📓日志` 之间循环
  - 日志类型会显示图片路径输入栏，多个路径用逗号分隔
  - 日志正文和图片路径栏支持直接粘贴剪贴板图片；先写入 star-panel 暂存 cache，提交成功后清理

---

## 5. 组件说明

### Panel.qml

主窗口组件，`PanelWindow` 类型。

| 属性 | 值 |
|------|-----|
| 宽度 | 默认 420px，可调 280–900px，距右边缘 8px |
| 高度 | 全屏 |
| 定位 | 右侧（WlrLayer anchored） |
| 动画 | 默认展开 280ms，收起约 190ms，切页约 174ms |
| 背景 | 主题色渐变、16px 圆角和轮廓阴影 |

**关键实现细节:**
- 使用 `WlrLayershell.namespace: "qs-star-panel"` 标识（layer 为 `WrlLayer.Top`）
- `reveal` 表示展开比例，窗口在 `panelVisible || reveal > 0` 时显示。连续开关时从当前位置反向，按剩余距离调整时长。隐藏时改变面板宽度不会重新显示窗口。
- `Config.qml` 根据展开时长计算收起、切页和悬停反馈的时长。在设置中减到 0ms 可关闭这些动效。快速输入在打开时立即获得焦点，搜索和列表不会被延时聚焦打断。
- `PanelIcon` 绘制图标，`FilterCombo`、`EntrySearch` 和 `EntrySurface` 统一三页的筛选、搜索和条目样式。宽面板并排显示筛选与搜索，窄面板自动换行并减少日志缩略图。
- `PanelPopup` 仅为弹窗添加入场动画，关闭时立即处理焦点和编辑状态。
- 通过 `ReloadCoordinator.qml` 管理三类列表的并行加载、独立加载/错误状态、15 秒超时和排队刷新；刷新失败不会清空已有数据
- 快速捕获、编辑、删除、Todo 动作和剪贴板图片助手由 `ProcessGuard.qml` 统一设置 15 秒超时；超时会停止进程并保留可重试的输入/编辑状态
- 删除命令绑定当前类型与 ID 进行二次确认；编辑弹窗关闭前会确认是否丢弃未保存修改

### TodoList.qml

待办列表，直接从 `starcatch todo list --all` 输出解析。

| 可视化 | 含义 |
|--------|------|
| 🔴 红色指示条 | P0 高优先级 |
| 🟡 橙色指示条 | P1 中优先级 |
| 🟢 绿色指示条 | P2/P3 低优先级 |
| `⬜` → `○` | 待办 |
| `✅` → `✓` | 已完成（删除线样式） |
| `📦` → `📦` | 已归档 |
| 红色日期 | 已过期 |
| 橙色日期 | 2 天内到期 |

待办列表还支持按项目过滤。项目值来自 Todo 的 `project` 字段；缺失、`null` 或空白值
统一显示为“未分类”。项目选项覆盖所有状态的待办，而不是仅当前状态，因此切换 Pending、
Done 或 Archived 时可以继续使用同一项目选择。默认筛选为“全部项目”。

CLI 输出通过 `--json` 选项返回 JSON，面板用 `JSON.parse()` 解析:

```
starcatch --json todo list --all  →  [{ id, title, priority, status, due_date, project, tags, ... }, ...]
starcatch --json idea list -d 7   →  [{ id, title, content, source, tags, ... }, ...]
starcatch --json log list -d N    →  [{ id, content, mood, tags, images, ... }, ...]
starcatch --json log list --all   →  [{ id, content, mood, tags, images, ... }, ...]
```

对应映射函数: `mapTodos()` / `mapIdeas()` / `mapLogs()`（`EntryMapper.js`）。

### IdeaList.qml

灵感列表，从 `starcatch idea list -d 7` 输出解析。
显示标题（粗体）+ 内容摘要（单行省略）。

### LogList.qml

日志列表从 `starcatch log list -d N` 或 `starcatch log list --all` 输出解析，范围由“今天 / 近 3 天 / 近 7 天 / 近 30 天 / 全部”筛选项决定，默认并持久化为 3 天。切换范围时只重新获取日志，文本搜索继续作用于当前范围。
“全部”筛选要求使用支持 `log list --all` 的 Starcatch 版本；面板不会对旧版 CLI 做降级。
显示标题 + 内容（最多 2 行，自动换行），并在每个带图条目的右侧显示最多 3 张与条目等高的缩略图；更多图片以 `+N` 标记。点击条目打开详情，点击缩略图则只进入对应大图预览。
详情弹窗会读取 Starcatch 缓存后的 `images` 路径并显示缩略图与文件名；编辑日志时可替换图片路径，清空图片路径后保存会调用 `--clear-images`。

### QuickInput.qml

快速输入组件。无图片时将文本通过 pipe 模式提交到 Starcatch；日志附带图片路径时改用 `starcatch log add` 并追加 `--image` 参数。日志元数据解析和图片路径规范化由共享的 `EntryInput.js` 提供，编辑弹窗复用同一规则。`ClipboardImagePaste.qml` 调用随 `src/` 一起部署的 `clipboard-image.sh` 读取 Wayland 剪贴板图片，提交成功后由 Starcatch 持久化到 image-cache，并清理面板暂存文件。

```bash
# 内部执行的命令示例
echo "买个奶茶" | starcatch pipe todo
echo "写个新项目" | starcatch pipe idea
echo "今天好累" | starcatch pipe log
starcatch log add "今天好累" --image /tmp/a.png --image /tmp/b.jpg
```

三种类型循环切换: `📋待办 → 💭灵感 → 📓日志`

### Colors.qml

主题色单例（普通 Item 单实例，非 `pragma Singleton`）。从 `theme.json` 加载 Matugen 色，fallback 到 Catppuccin Mocha。
启动时由 `Config.settingsLoader` 完成后调用 `theme.initFromSettings()` 统一驱动，避免 matugen 闪现。
Matugen 模式下通过 `Timer { interval: 3000 }` 轮询文件变化，实现热更新。

### Config.qml

配置单例（普通 Item 单实例，非 `pragma Singleton`），集中管理参数:
- `panelWidth`: 420
- `panelMargin`: 8
- `panelRadius`: 16
- `animationDuration`: 280（毫秒，可选 0 或 100–600）
- `defaultTab`: 0
- `uiScale`: 0.8 ~ 1.6，统一调整文字与控件密度；`fontTiny` 到 `fontXl` 由该比例派生
- `themeName`: "" (Matugen 自动) / "mocha" / "latte" / "frappe" / "macchiato"
- `todoFilter`: "Pending" / "Done" / "Archived"
- `todoProjectFilter`: `""`（全部项目）/ `null`（未分类）/ 项目名字符串；按项目筛选的选择会持久化
- `logFilterDays`: 0（全部）/ 1 / 3 / 7 / 30（默认 3）

> 注：自动刷新间隔（30000ms）由 `ReloadCoordinator.qml` 的 `autoRefreshTimer` 管理；
> `starcatch` 二进制路径由 `Config.starcatchPath` 统一提供；如不在 `PATH` 中，
> 可在启动面板前设置 `STARCATCH_BIN=/path/to/starcatch`。

---

## 6. Hyprland 集成

### 6.1 快捷键绑定（已配置 ✅）

添加到 `~/.config/hypr/hyprland.lua`:

```lua
-- StarPanel 负一屏 (Quickshell)
hl.bind(mainMod .. " + I", hl.dsp.exec_cmd("qs -c star-panel ipc call panel toggle"))
```

已配置在 `hyprland.lua` 中，快捷键 **Super + I**~

### 6.2 开机启动（已配置 ✅）

```lua
-- 在 hyprland.start 事件中
hl.exec_cmd("qs -c star-panel --daemonize")
```

已添加到 `hyprland.lua` 的 `hyprland.start` 回调中~

### 6.3 Layer Rule（已配置 ✅）

star-panel 使用 `WrlLayer.Top` 的 `PanelWindow`，
不适用普通 Hyprland `windowrulev2`，需用 `layer_rule`：

```lua
hl.layer_rule({
  match = { namespace = "qs-star-panel" },
  name = "star-panel-blur",
  blur = true,
  ignore_alpha = 0,
})
```

已配置 blur 效果。

### 6.4 集成拓扑

```
Hyprland
 ├── bind Super+I ──→ qs ipc call panel toggle
 ├── hyprland.start ──→ qs --daemonize (开机启动)
 │
  └── star-panel (WrlLayer.Top)
      ├── layer_rule: blur enabled
      └── Process ──→ starcatch CLI ──→ SQLite DB
```

---

## 7. 开发指南

### 7.1 本地调试

```bash
cd /data/project/star-panel

# 前台启动查看日志
quickshell -c star-panel -v

# 提交前验证（不会停止或重启当前 Quickshell）
bash test/validate.sh

# 修改后无需重启 QS（Quickshell 支持热重载）
killall quickshell && quickshell -c star-panel --daemonize
```

### 7.2 常见开发问题

**Q: QML 文件修改后需要重启吗？**
A: 是的，Quickshell 支持 `Quickshell.reload(true)` 热重载，但目前 star-panel 未实现自动监听。
可手动 `qs -c star-panel kill && quickshell -c star-panel --daemonize`。

**Q: 如何添加新的数据源？**
A: 在 Panel.qml 的 `dataFetcher` Item 下添加新的 `Process` 组件，
在 `onStreamFinished` 中调用 `JSON.parse()` 解析（CLI 需加 `--json` 选项），
然后将结果赋值给对应属性。

**Q: 为什么用了 `theme` 而不是 `colors`？**
A: QML 的作用域链查找规则：
`Colors { id: theme }` 声明在 PanelWindow 根元素中，
所有子组件（包括通过 `StackLayout` 加载的 QML 文件）都可以直接通过 `theme` 访问到。
这是 QML 的 ID 作用域机制。

### 7.3 QML 注意事项

- `PanelWindow` 不支持 `x/y` 属性（由 WlrLayershell 协议管理位置）
- 使用 `implicitWidth` / `implicitHeight` 代替 `width/height`（避免 deprecation warning）
- `Behavior` 不能绑定到 `readonly property` 上
- `Qt.callLater(fn)` 的参数必须是函数，不能是 `obj.method`（需要用 `function() { obj.method(); }`）

---

## 8. 故障排查

### 8.1 启动失败

```bash
# 查看详细日志
quickshell -c star-panel -v 2>&1

# 检查 QS 版本
quickshell --version  # 需要 ≥ 0.3.0
```

**常见错误:**

| 错误 | 原因 | 解决 |
|------|------|------|
| `Type Panel unavailable` | QML 语法错误 | 检查 `src/Panel.qml` 最后几行 |
| `Cannot assign to non-existent property` | 属性名错误或类型不匹配 | 检查 QML 属性声明 |
| `TypeError: ... is not a function` | 方法调用方式错误 | 用 `function() { obj.method(); }` |
| `MultiEffect is not a type` | 缺少 Qt 图形效果模块 | 移除 MultiEffect 或用简单半透明替代 |
| `Property value set multiple times` | 重复的 `Component.onCompleted` | 确保只有一个 |

### 8.2 数据显示异常

```bash
# 先确认 CLI 本身能正常工作
starcatch todo list --all
starcatch idea list -d 7
starcatch log list -d 3  # 面板会按当前筛选项传入 1 / 3 / 7 / 30，或使用 --all
```

如果 CLI 正常但面板无数据，检查 `parseTodos()`/`parseIdeas()`/`parseLogs()` 的 JSON 字段映射是否与 CLI `--json` 输出一致。

### 8.3 IPC 不响应

```bash
# 确认实例在运行
qs -c star-panel list

# 手动测试 IPC
qs -c star-panel ipc call panel toggle

# 如果实例是 dead 状态，重新启动
quickshell -c star-panel --daemonize
```

---

## 附录: Quickshell 参考

### 常用 WlrLayershell 属性

| 属性 | 说明 |
|------|------|
| `WlrLayershell.namespace` | 窗口标识 |
| `WlrLayershell.layer` | 层: `WrlLayer.Background / Bottom / Top / Overlay`（本项目用 `Top`） |
| `exclusionMode` | 是否排除出布局: `Ignore / Normal` |
| `focusable` | 是否可获取焦点 |
| `anchors.top/bottom/left/right` | 锚定方向 |

### IPC 通信

```qml
// 服务端（Panel.qml 内）
IpcHandler {
    target: "panel"
    function toggle() { ... }
}

// 客户端（命令行）
qs -c star-panel ipc call panel toggle
```

---

> 🌟 星光不问赶路人 — 溯星逆流追寻星渺
>
> _Built with ♥ for Hyprland + Quickshell + Starcatch_
