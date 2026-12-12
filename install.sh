#!/usr/bin/env bash
set -euo pipefail

KIT_ROOT="$(cd "$(dirname "$0")" && pwd)"
SKILL_NAME="flutter-safe-coding"
SKILL_SRC="$KIT_ROOT/skills/$SKILL_NAME"

link_path() {
  local src="$1"
  local dst="$2"
  mkdir -p "$(dirname "$dst")"
  if [[ -L "$dst" ]]; then
    rm "$dst"
  elif [[ -e "$dst" ]]; then
    echo "⚠️  跳过非软链接既有路径（请手动确认）: $dst" >&2
    return 0
  fi
  ln -s "$src" "$dst"
  echo "   linked: $dst -> $src"
}

echo "==> 安装跨 Agent 单一真源 Skill 软链接（Antigravity / Codex / Claude Code）"
link_path "$SKILL_SRC" "$HOME/.agents/skills/$SKILL_NAME"
link_path "$HOME/.agents/skills/$SKILL_NAME" "$HOME/.codex/skills/$SKILL_NAME"
link_path "$HOME/.agents/skills/$SKILL_NAME" "$HOME/.claude/skills/$SKILL_NAME"

echo ""
echo "✅ 安装完成！（零仓库修改，未改动任何业务项目）"
echo "用法：在 Codex / Claude Code / Antigravity 中写代码前调用 $SKILL_NAME。"
