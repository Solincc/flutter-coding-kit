# Flutter Safe Coding Kit

一套跨 Agent（**Antigravity / Codex / Claude Code**）的 Flutter 编码规范 Skill，在 AI **写代码之前** 从根源防住常见线上事故与「打补丁式」代码。

与代码审查工具配合使用：**写前预防（本仓库） + 提交前拦截（`flutter-review-kit`）**。

## 覆盖的核心工程问题

1. **根因优先（反打补丁）**：禁止在巨型 Widget 里堆 `if (!mounted)`、空 `setState(() {})` 或局部布尔补丁，先理清生命周期归属。
2. **第三方库与原生 SDK**：禁止未授权加依赖；SDK / `MethodChannel` 必须走防腐层；播放器/相机/Surface 显式管理租约与释放。
3. **运行环境与配置环境**：`.env` / `--dart-define` 隔离环境配置；Debug/沙箱开关默认 `false` 且禁写生产配置；显式适配多平台（iOS / Android / Web / Desktop）差异。
4. **安全与隐私**：禁硬编码密钥与敏感日志；深链/`extra` 边界校验；64 位 ID 保持 `String`、Raw `Map` 止步 Data 层；401 单轮并发刷新锁。
5. **支付与金额精度**：客户端用整数分（`int cents`）计算；服务端验单并核对金额；三方支付无回调切回前台释放锁；未知态查单而非判失败；`PopScope` 防连点退出；缺失金额保持 `null` 展示 `--`。
6. **弱网、防连点与并发**：防 Double-Push / 重复提交；按需关闭框架后台指数退避重试；禁 UI 内 N+1；异步回调校验代次与会话。
7. **断网后恢复**：区分主/次模块降级与重试；前后台/重连触发幂等代次刷新；`dispose`/`onDispose` 释放 `CancelToken`/`Timer`/`StreamSubscription`。
8. **缓存与本地存储**：凭证进 `SecureStorage`，业务数据经 Repository 进本地库（禁直访 DAO），缓存带 `schemaVersion` + TTL + 容量上限。
9. **切换账号（会话隔离）**：用户态 Provider 绑定 `userId` 真源；切号清理内存缓存/游标/草稿/推送与 IM 绑定；异步落盘与提交前重校 `boundUserId == currentUserId`。

## 快速开始

### 1. 克隆并安装（macOS / Linux）

```bash
git clone https://github.com/Solin-lucky/flutter-coding-kit.git
cd flutter-coding-kit
bash install.sh
```

Windows（PowerShell）：

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

安装脚本会在 `~/.agents/skills/flutter-safe-coding` 建立真源软链，并自动同步到 `~/.codex/skills/` 与 `~/.claude/skills/`，**不修改任何业务仓库文件**。

### 2. 日常使用

在 **Antigravity / Codex / Claude Code** 中写新功能、重构或修 Bug 前，提示 Agent 加载 `flutter-safe-coding` Skill 即可。

### 3. 可选：为特定项目追加私有规则

在本地创建（不进入任何开源仓库）：

```text
~/.config/flr-projects/<你的项目目录名>/coding_rules.md
```

写入该项目的 UIKit 组件名、日志工具、鉴权 Provider 等专属约束，Agent 会在编码时自动一并遵守。

## 卸载

```bash
bash uninstall.sh
```
