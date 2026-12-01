[CmdletBinding()]
param(
  [Parameter(Mandatory=$true)][string]$ProjectPath,
  [switch]$Force,
  [switch]$Check
)

$ErrorActionPreference = 'Stop'
$workspaceRoot = Split-Path -Parent $PSScriptRoot
. (Join-Path $workspaceRoot 'automations/project-path.ps1')
$skillSource = Join-Path $workspaceRoot '.agents\skills\endsession\SKILL.md'
$claudeSource = Join-Path $workspaceRoot '.claude\commands\endsession.md'
$startSource = Join-Path $workspaceRoot '.claude\commands\startsession.md'
if (-not (Test-Path $skillSource) -or -not (Test-Path $claudeSource) -or -not (Test-Path $startSource)) { throw 'Protocol source files not found.' }
if ($Check -and $Force) { throw 'Choose Check or Force.' }
$project = Get-AhkProjectDirectory -ProjectPath $ProjectPath

$targets = @{
  (Get-AhkChildPath -Root $project -RelativePath '.agents/skills/endsession/SKILL.md') = $skillSource
  (Get-AhkChildPath -Root $project -RelativePath '.claude/commands/endsession.md') = $claudeSource
  (Get-AhkChildPath -Root $project -RelativePath '.claude/commands/startsession.md') = $startSource
}
$legacy = Get-AhkChildPath -Root $project -RelativePath '.codex/skills/endsession/SKILL.md'
if (Test-Path -LiteralPath $legacy) { $targets[$legacy] = $skillSource }
$drift = @()
foreach ($target in ($targets.Keys | Sort-Object)) {
  if (Test-Path -LiteralPath $target -PathType Leaf) {
    $current = (Get-Content -LiteralPath $target -Raw -Encoding UTF8) -replace '\r\n', "`n"
    $expected = (Get-Content -LiteralPath $targets[$target] -Raw -Encoding UTF8) -replace '\r\n', "`n"
    if ($current -ceq $expected) { continue }
    if (-not $Force) {
      $drift += $target
      if (-not $Check) { Write-Warning "Preserved local variant: $target" }
      continue
    }
  }
  if ($Check) { $drift += $target; continue }
  $parent = Split-Path -Parent $target
  New-Item -ItemType Directory -Force -Path $parent | Out-Null
  Copy-Item -LiteralPath $targets[$target] -Destination $target -Force:$Force
  Write-Output "Instalado: $target"
}
if ($Check -and $drift.Count) { throw "Missing or divergent adapters: $($drift -join ', ')" }
