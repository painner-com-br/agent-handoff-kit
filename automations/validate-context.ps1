[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$ProjectPath)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'project-path.ps1')
$project = Get-AhkProjectDirectory -ProjectPath $ProjectPath
$ai = Get-AhkChildPath -Root $project -RelativePath '.ai' -Directory
$required = @('AGENTS.md','INDEX.md','CURRENT_STATE.md','TASKS.md','DECISIONS.md','CHANGELOG_AI.md','NEXT_SESSION.md','WORKFLOW.md')
$paths = @{}
foreach ($file in $required) {
    $paths[$file] = Get-AhkChildPath -Root $project -RelativePath ".ai/$file"
}
$missing = @($required | Where-Object { -not (Test-Path -LiteralPath $paths[$_] -PathType Leaf) })
if ($missing.Count -gt 0) { throw "Missing required files in ${ai}: $($missing -join ', ')" }
foreach ($dir in @('sessions','handoffs')) {
    $path = Get-AhkChildPath -Root $project -RelativePath ".ai/$dir" -Directory
    if (-not (Test-Path -LiteralPath $path -PathType Container)) { throw "Missing directory: $dir" }
}
foreach ($file in $required) {
    if ([string]::IsNullOrWhiteSpace((Get-Content -LiteralPath $paths[$file] -Raw -Encoding UTF8))) {
        throw "Empty context file: $file"
    }
}
Write-Output "Context structure valid: $ai"
