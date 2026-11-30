[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$ProjectPath)
$ErrorActionPreference = 'Stop'
$ai = Join-Path $ProjectPath '.ai'
$required = @('AGENTS.md','INDEX.md','CURRENT_STATE.md','TASKS.md','DECISIONS.md','CHANGELOG_AI.md','NEXT_SESSION.md','WORKFLOW.md')
$missing = @($required | Where-Object { -not (Test-Path -LiteralPath (Join-Path $ai $_) -PathType Leaf) })
if ($missing.Count -gt 0) { throw "Missing required files in ${ai}: $($missing -join ', ')" }
foreach ($dir in @('sessions','handoffs')) {
    if (-not (Test-Path -LiteralPath (Join-Path $ai $dir) -PathType Container)) { throw "Missing directory: $dir" }
}
foreach ($file in $required) {
    if ([string]::IsNullOrWhiteSpace((Get-Content -LiteralPath (Join-Path $ai $file) -Raw -Encoding UTF8))) {
        throw "Empty context file: $file"
    }
}
Write-Output "Context structure valid: $ai"
