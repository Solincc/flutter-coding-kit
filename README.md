# Flutter Safe Coding Kit

一套跨 Agent（**Antigravity / Codex / Claude Code**）的 Flutter 编码规范 Skill，结合 **Anthropic Claude Code 官方最佳实践** 与 **@poteto（Lauren Tan）`pstack` 工程方法论**，在 AI **写代码之前** 从根源防住常见线上事故与「打补丁式」代码。

与代码审查工具配合使用：**写前预防（本仓库） + 提交前拦截（[`flutter-review-kit`](https://github.com/Solin-lucky/flutter-review-kit)）**。

## 工程工作流（Explore → Plan → Code → Verify）

1. **Explore First（先调查再动手）**：改代码前先追踪调用链、生命周期归属与现有实现；修 Bug 先复现并定位根因，证伪的假设立即丢弃。
2. **Plan Verifiable Units（先定边界与可验证单元）**：拆分为可独立验证的小单元，提前梳理跨模块边界、异常与弱网/切号路径。
3. **Code with Discipline（10 大核心域红线）**：
   - **根因优先（反打补丁）**：禁空 `setState(() {})`，不在大文件里堆 flag / `if (!mounted)` 补丁。
   - **第三方库与原生 SDK**：禁未授权加依赖；SDK / `MethodChannel` 走防腐层；Surface/播放器显式租约。
   - **运行环境与配置环境**：`.env` / `--dart-define` 隔离配置；Debug/沙箱开关默认 `false` 且禁写生产配置；显式适配多平台。
   - **安全与隐私**：禁硬编码密钥与敏感日志；深链/`extra` 边界校验；64 位 ID 保持 `String`、Raw `Map` 止步 Data 层；401 单轮并发刷新锁。
   - **支付与金额精度**：定点数分（`int cents`）运算；服务端验单并核对金额；三方支付无回调切回前台释放锁；未知态查单而非判失败；`PopScope` 防退出；缺失金额展示 `--`。
   - **弱网、防连点与并发**：防 Double-Push/重复提交；按需关闭框架后台指数退避重试；禁 UI 内 N+1；异步回调校验代次与会话。
   - **断网后恢复**：区分主/次模块降级与重试；前后台/重连触发幂等代次刷新；及时释放 `CancelToken`/`Timer`/`StreamSubscription`。
   - **缓存与本地存储**：凭证进 `SecureStorage`，业务数据经 Repository 进本地库（禁直访 DAO），缓存带 `schemaVersion` + TTL + 容量上限。
   - **切换账号（会话隔离）**：用户态 Provider 绑定 `userId` 真源；切号清理缓存/游标/草稿/IM 绑定；异步落盘与提交前重校 `boundUserId == currentUserId`。
   - **UIKit 与 L10n**：复用项目设计 Token、组件与国际化。
4. **Deslop & Prove It Works（去噪与行为验证）**：提交前自查清理多余注释、空壳抽象与死开关；测试外部行为（乱序异步、断网、切号）而非内部实现细节，并跑通真实静态检查与单测。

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

### 3. 可选：为特定项目追加私有规则（并屏蔽臃肿的团队 `AGENTS.md`）

在本地创建（不进入任何开源仓库）：

```text
~/.config/flr-projects/<你的项目目录名>/coding_rules.md
```

写入该项目的 UIKit 组件名、日志工具、鉴权 Provider 及 **CI 硬红线精华（< 1 KB）**，Agent 会在编码时自动一并遵守。

> **为什么推荐搭配「上下文瘦身 + 局部覆盖」？**  
> 如果你的全局规则混杂了其他原生平台/技术栈，或公司仓库自带过于臃肿的 `AGENTS.md`（超出 Anthropic 200 行 / Codex 32 KiB 推荐上限），常驻上下文会严重稀释本 Skill 的执行力：
> - **全局底座**：用 `~/.agents/AGENTS.md` 作为 < 50 行通用协作原则的单一真源，软链至 `~/.claude/CLAUDE.md`、`~/.codex/AGENTS.md` 与 `~/.gemini/GEMINI.md`，原生 Android / iOS 等其他技术栈（如 [`ios-coding-kit`](https://github.com/Solin-lucky/ios-coding-kit)）拆成独立按需 Skill；
> - **Codex 局部覆盖**：用本地 `AGENTS.override.md` + `.git/info/exclude` 顶掉大体积 `AGENTS.md`（零改动 `.gitignore`），并在其中加 1 行条件引导：「编写或重构 Flutter 业务代码前加载 `flutter-safe-coding`」；
> - **完整实践指南**：见 [《当团队 AGENTS.md 过于臃肿：如何在零改动公司仓库的前提下重构个人多 Agent 工程体系》](docs/ai-context-hygiene-and-skills.md)。

## 触发策略：为什么不做成无条件全自动？

- `flutter-safe-coding` 自带语义匹配元数据，建议配合项目路由做**「有条件自动触发」**（写/改 Flutter 业务逻辑时自动加载，纯问答或单行文案调整跳过，避免上下文膨胀）。
- 提交前门禁请配合 [**`flutter-review-kit`**](https://github.com/Solin-lucky/flutter-review-kit)：写完代码后，在**干净新会话**里用 `/flutter-review` 做提交前独立审查。

## 卸载

```bash
bash uninstall.sh
```

## 参考与致谢

- [Anthropic — Claude Code Best Practices & Agentic Coding](https://www.anthropic.com/engineering/claude-code-best-practices)（`Explore → Plan → Code → Commit` 工作流、精简上下文、可验证检查与 Good/Bad 示例规范）
- [anthropics/skills](https://github.com/anthropics/skills)（Agent Skills `SKILL.md` + `references/` 渐进式加载结构）
- [@poteto (Lauren Tan) — pstack / poteto-mode](https://github.com/poteto/pstack)（根因优先 `principle-fix-root-causes`、可验证单元拆分、去噪 `/unslop` 与行为验证 `principle-prove-it-works`）
- [obra/superpowers](https://github.com/obra/superpowers)（先设计后编码、工作区隔离与行为驱动验证理念）
