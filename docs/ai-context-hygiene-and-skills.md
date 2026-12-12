# 当团队 `AGENTS.md` 过于臃肿：如何在零改动公司仓库的前提下重构个人多 Agent 工程体系

> 在多人协作的公司仓库里，你往往改不动团队那份不断膨胀、过于臃肿的 `AGENTS.md`，也同时在使用 **Claude Code / Codex / Antigravity** 等多个 AI 编程工具。本文总结了一套**零侵入团队仓库、跨多 Agent 同步、且能同时防住「上下文腐烂（Context Rot）」与「补丁式代码」**的工程实践。

---

## 一、三个真实痛点：为什么 AI 越用越容易「失忆」和「打补丁」？

1. **全局配置跨技术栈膨胀**：很多人习惯把原生 Android / iOS、Flutter、后端、个人偏好全塞进全局规则文件。结果在做跨平台（Android / iOS）Flutter 开发时，模型每次都要先吞掉大量与当前任务无关的原生平台或后端规则，注意力被严重稀释。
2. **团队 `AGENTS.md` 过于臃肿**：仓库里的 `AGENTS.md` 往往沉淀了历史架构、流程分级、各类补丁与模块禁用红线。**Anthropic 官方**明确建议将根级指令控制在 **200 行以内**（Claude Code 在超过约 **40k 字符** 时会触发性能提示）；**OpenAI Codex 官方**也默认将项目指令读取上限设为 **32 KiB**（`project_doc_max_bytes`）；**HumanLayer** 等一线工程团队更主张把常驻核心压到 **60 行以内**。当过于臃肿的全局规则与团队规则同时常驻上下文时，真正关键的工程约束反而容易被模型跳过。
3. **写代码与审查混在同一长上下文里**：在刚写完代码的同一个会话里让 AI “顺手自审”，模型很容易顺着自己的实现假设放过竞态、生命周期或支付未知态缺陷。

---

## 二、解决思路：四层正交架构（不冲突、100% 互补）

核心原则只有一句话：**常驻底座极简化，技术规范原子化（按需加载），项目红线本机化。**

| 层级 | 载体 | 职责边界 | 目标体积 |
| :--- | :--- | :--- | :--- |
| **1. 全局元规则** | `~/.agents/AGENTS.md`（软链至各 Agent） | 只放跨语言通用协作原则（如 Karpathy 四原则：先想后写、简洁优先、精准修改、目标驱动） | **< 2 KB（~20–50 行）** |
| **2. 写前预防 Skill** | [`flutter-coding-kit`](https://github.com/Solin-lucky/flutter-coding-kit)（`flutter-safe-coding`） | 写 Flutter 代码前按需加载：`Explore → Plan → Code → Verify` + 9 大工程域红线 + Good/Bad 模板 | **~120 行 + 按需 `references/`** |
| **3. 提交前门禁 Skill** | [`flutter-review-kit`](https://github.com/Solin-lucky/flutter-review-kit)（`flr-review` + `flutter-pre-commit-review`） | 提交前在**干净上下文**触发：1 秒确定性脚本 + P0/P1 深度语义审查 | **< 50 行 + 零依赖脚本** |
| **4. 其他平台/技术栈备存** | 按技术栈独立拆库（如 [`ios-coding-kit`](https://github.com/Solin-lucky/ios-coding-kit) 等原生 Android / iOS / 后端 Skill） | 特定原生平台规则独立存放，写 Flutter 跨平台代码时不进入上下文 | **按需加载** |
| **5. 本机项目增量** | `~/.config/flr-projects/<repo>/` | 放该团队仓库的 **< 1 KB 硬红线精华**（`coding_rules.md` / `extra_rules.md`）与联动脚本（`extra_checks.sh`） | **< 1 KB（10–20 行）** |

### 全局规则如何做到「多 Agent 单一真源」？
各家工具全局规则路径不统一：**Claude Code** 读 `~/.claude/CLAUDE.md`，**Codex** 读 `~/.codex/AGENTS.md`，**Antigravity** 读 `~/.gemini/GEMINI.md`（单独写进 `AGENTS.md` 并不会让 Claude Code 自动读取）。

最干净的做法是以 `~/.agents/AGENTS.md` 为唯一真源，用软链同步到各 Agent：

```bash
mkdir -p ~/.agents ~/.claude ~/.codex ~/.gemini
ln -sf "$HOME/.agents/AGENTS.md" "$HOME/.claude/CLAUDE.md"
ln -sf "$HOME/.agents/AGENTS.md" "$HOME/.codex/AGENTS.md"
ln -sf "$HOME/.agents/AGENTS.md" "$HOME/.gemini/GEMINI.md"
```

### 为什么拆分后「不会削弱原子性」？
- Skills（`SKILL.md`）在现代 Agent Harness 中采用**渐进式披露（Progressive Disclosure）**：平时只加载几行 YAML 元数据，只有命中任务时才拉入正文；写代码加载 `flutter-safe-coding`，提交前新开会话加载 `flutter-pre-commit-review`，彼此**正交互补**。
- 真正削弱 Skill 执行力的，从来不是其他按需 Skill，而是**超出官方推荐阈值、过于臃肿的常驻 `CLAUDE.md` / `AGENTS.md`**。

---

## 三、不改公司仓库，多 Agent 如何屏蔽过于臃肿的团队 `AGENTS.md`？

不同工具加载规则文件的机制不同，无需修改团队 `.gitignore` 或 `AGENTS.md`：

### 1. Claude Code（天然不加载 `AGENTS.md`）
Claude Code 默认只读取 `CLAUDE.md` 与 `.claude/`，**不会自动读取 `AGENTS.md`**（前提是仓库根目录没有主动引用它的 `CLAUDE.md`）。保持 `~/.claude/CLAUDE.md` 在 20–50 行，按需调用 Skill 即可。

### 2. Codex（用本地 `AGENTS.override.md` + `.git/info/exclude` 局部顶掉）
Codex 会自动读取仓库根目录的 `AGENTS.md`，但同级存在 `AGENTS.override.md` 时会**优先覆盖**：

```bash
# 1. 只在本地 Git 忽略该文件，不改 .gitignore、不进 PR
echo "AGENTS.override.md" >> /path/to/your-team-repo/.git/info/exclude
```

在仓库根目录新建 `AGENTS.override.md`（仅几行）：

```markdown
编码严格遵循 `flutter-safe-coding` Skill 与 `~/.config/flr-projects/<your-repo>/coding_rules.md`。
编写或重构 Flutter 业务代码前自动加载 `flutter-safe-coding`（纯问答或单行文案调整可跳过）。
提交前运行 `flr-review` / `flutter-pre-commit-review`。
```

### 3. Antigravity（用明确指令覆盖繁琐流程）
Antigravity 会自动注入工作区 `AGENTS.md`，但大多数团队规范都规定「用户当前明确指令优先于一般流程」。在全局规则或任务首句显式收口即可：
> 编码流程以 `flutter-safe-coding` 为准，硬红线以本机 `coding_rules.md` 为准；跳过长文档里的繁琐分级与提案步骤。

---

## 四、⚠️ 跳过大 `AGENTS.md` 后必须补上的一块拼图：CI 红线桥接

屏蔽团队过于臃肿的流程文档后，**绝对不能漏掉团队 CI / PR 门禁的硬性禁令**（例如：禁止修改生成文件 `*.g.dart`、禁止 `print()`、禁止硬编码未国际化文案、禁止跨模块直接依赖、禁止绕过设计 Token、Android / iOS 原生权限与平台差异守卫等）。

最佳实践是把这些零容忍禁令浓缩成 **8–15 行（< 1 KB）**，放进本机：
- `~/.config/flr-projects/<repo>/coding_rules.md`（给编码 Skill 看）
- `~/.config/flr-projects/<repo>/extra_rules.md`（给审查 Skill 看）

既避免了常驻上下文超出官方推荐阈值，又保证写出来的代码一次过团队 CI。

---

## 五、为什么不把编码和审查做成「无条件全自动强拦截」？

- **编码规范（`flutter-coding-kit`）适合「有条件自动触发」**：通过 `AGENTS.override.md` 或路由规则引导「写/改业务代码时自动加载，纯问答/改错别字跳过」，避免误触发浪费 Token。
- **提交前审查（`flutter-review-kit`）刻意不做成强制阻塞 Hook**：
  1. 不改动团队 `.husky` / `.git/hooks`，零仓库侵入。
  2. AI 深度审查耗时十秒到数十秒，强行卡在每次 WIP `git commit` 上会破坏开发心流。
  3. **需要干净上下文**：第一层终端脚本 `flr-review`（< 1 秒）可随时自动或手动跑；第二层 AI 语义审查（`/flutter-review`）保留在准备正式提交/PR 时用**独立新会话**触发，避免“自己改自己审”的盲区。

---

## 参考与延伸阅读

- **Anthropic Engineering** — [Claude Code: Best practices for agentic coding](https://www.anthropic.com/engineering/claude-code-best-practices) & [How the Claude Code team does code review](https://claude.dev/blog/solving-code-review-at-anthropic/)
- **Anthropic** — [anthropics/skills](https://github.com/anthropics/skills)（`SKILL.md` + `references/` 渐进式加载）
- **Lauren Tan (`@poteto`)** — [poteto/pstack](https://github.com/poteto/pstack) & [Unstructured text is a liability](https://x.com/poteto/status/2128593148456898836)
- **HumanLayer** — Writing a good `CLAUDE.md`（精简核心上下文与按需索引理念）
- **OpenAI Codex** — [Codex `AGENTS.md` / `AGENTS.override.md` Discovery](https://developers.openai.com/codex/guides/agents-md) & [Code Review Guide](https://developers.openai.com/codex/guides/code-review)
- **Andrej Karpathy** — LLM Coding Principles（先想后写、简洁优先、精准修改、目标驱动）
