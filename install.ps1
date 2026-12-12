$ErrorActionPreference = "Stop"
$KitRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$SkillName = "flutter-safe-coding"
$SkillSrc = Join-Path $KitRoot "skills\$SkillName"

function Link-Directory([string]$Src, [string]$Dst) {
  $Parent = Split-Path -Parent $Dst
  if (-not (Test-Path $Parent)) { New-Item -ItemType Directory -Path $Parent -Force | Out-Null }
  if (Test-Path $Dst) {
    $Item = Get-Item $Dst -Force
    if ($Item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
      cmd /c rmdir "$Dst" | Out-Null
    } else {
      Write-Warning "跳过非链接既有路径：$Dst"
      return
    }
  }
  New-Item -ItemType Junction -Path $Dst -Target $Src | Out-Null
  Write-Host "   linked: $Dst -> $Src"
}

Write-Host "==> 安装跨 Agent 单一真源 Skill（Antigravity / Codex / Claude Code）"
$CanonicalDst = Join-Path $HOME ".agents\skills\$SkillName"
Link-Directory $SkillSrc $CanonicalDst
Link-Directory $CanonicalDst (Join-Path $HOME ".codex\skills\$SkillName")
Link-Directory $CanonicalDst (Join-Path $HOME ".claude\skills\$SkillName")

Write-Host "✅ 安装完成！在 Codex / Claude Code / Antigravity 中写代码前调用 $SkillName。"
