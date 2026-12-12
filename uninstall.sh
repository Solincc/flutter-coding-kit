#!/usr/bin/env bash
set -euo pipefail

for link in \
  "$HOME/.agents/skills/flutter-safe-coding" \
  "$HOME/.codex/skills/flutter-safe-coding" \
  "$HOME/.claude/skills/flutter-safe-coding"
do
  if [[ -L "$link" ]]; then
    rm "$link"
    echo "   removed symlink: $link"
  fi
done

echo "✅ 已完成卸载清理。"
