# Antigravity 官方桌面版深度汉化包 (v3.11 · 适配 2.40.0+)

专为 **Google Antigravity 桌面版**（Antigravity 2.x / Hub，已适配 v2.40.0+）打造的全量深度中文汉化包：纯本地零依赖解包与增量注入，保留模型思考等级（`Low / Medium / High / Extra / Max / XHigh`）原生英文及外部插件扩展块，不破坏原生应用逻辑。

---

## 🌟 汉化特性

1. **全界面深度汉化**：
   - **顶部导航与欢迎首页**：工作区、视图、窗口、帮助、文件、编辑、新建对话、自动化、自定义、项目、环境；首页动态欢迎语、公告与提示卡片。
   - **左侧边栏**：项目列表、分支/提交状态、协调器（Coordinators）、对话管理、置顶/取消置顶、归档、删除、项目选项、预输入搜索与筛选。
   - **右侧辅助面板**：子智能体（Subagents）、旁白提问（Side Questions）、后台任务（Background Tasks）、目标（Goals）、文档（Documents）、链接（Links）、终端（Terminals）、已修改文件（Files Changed）、生成产物（Artifacts）、工作树（Worktree）等。
   - **主交互区与输入栏**：
     - 提示词占位符、模型选择器、权限执行模式（极速模式 Turbo / 快速 / 在沙盒内自动执行 / 自动 / 总是询问 / 请求审阅）
     - `/btw` 旁白随口问、`/help` 回复浮窗、思考与运行耗时、撤销/复制/差异对比、表格/图片/代码浏览工具栏
   - **设置面板**：外观与对话布局、无障碍、常规执行与沙盒、模型与配额/积分、自定义与 MCP、浏览器下载与站点数据、开发者工具、系统通知、WSL 集成与自动更新。
   - **原生菜单与系统托盘**：托盘动态运行智能体计数、WSL 子菜单、右键菜单、退出确认与更新弹窗。

2. **智能引擎 & 自动适配更新**：
   - 支持新版 `app.asar` 纯本地零依赖解包与合并 `app.asar.unpacked`。
   - 仅移除自身汉化标记后增量挂载，**不破坏新版原生尾部初始化逻辑**。
   - 大小写自适应匹配、标点符号剥离还原、动态正则匹配、元素属性变更监听，并自动避开代码区、终端（`.xterm`）与 `<style>` 标签。

---

## 🚀 安装与使用

### 方式一：下载单文件 `.exe` 安装程序（最简单）
前往右侧 [Releases](https://github.com/hdzw1155/antigravity-chinese-pack/releases) 下载最新版 `Antigravity-Chinese-Pack-v3.11-Setup.exe`，双击即可自动解包、汉化并重启 Antigravity（无需额外安装 Node.js）。

### 方式二：双击一键完成（推荐源码运行，自动处理 `app.asar` 占用）
直接双击运行 [`一键汉化并重启.bat`](一键汉化并重启.bat)，脚本会自动关闭 Antigravity、解包并注入汉化包、切换 `app.asar` 并立即重开 Antigravity。

### 方式三：PowerShell 命令
```powershell
powershell -ExecutionPolicy Bypass -File ".\install.ps1" -Restart
```
如果当前 Antigravity 已经手动关闭，也可以省略 `-Restart`：
```powershell
powershell -ExecutionPolicy Bypass -File ".\install.ps1"
```

### 一键还原英文
如需还原为官方原生英文版：
```powershell
powershell -ExecutionPolicy Bypass -File ".\install.ps1" -Action Restore -Restart
```

---

## 📁 目录结构

- `一键汉化并重启.bat`：Windows 双击一键汉化并重启入口
- `install.ps1`：一键解包、安装、更新修复与还原管理脚本
- `asar-unpack.js`：纯 Node.js 零依赖 ASAR 解包器
- `zh-CN.js`：核心翻译词典与动态模式规则库（v3.11 · 已适配 v2.40.0+）
- `menu.js`：原生菜单、系统托盘、上下文右键菜单与对话框拦截器
- `src/SetupLauncher.cs` & `scripts/build-exe.ps1`：单文件 `.exe` 安装器源码与构建脚本
