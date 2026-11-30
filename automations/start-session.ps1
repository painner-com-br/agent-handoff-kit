[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$ProjectPath,
    [ValidatePattern('^[^\r\n]+$')][string]$Agent = 'unknown',
    [ValidatePattern('^[^\r\n]+$')][string]$Topic = 'work'
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'session-path.ps1')
& (Join-Path $PSScriptRoot 'validate-context.ps1') -ProjectPath $ProjectPath | Out-Null
$directory = Get-SessionDirectory -ProjectPath $ProjectPath
$branch = git -C $ProjectPath branch --show-current
if ($LASTEXITCODE -ne 0) { throw 'Could not read the Git branch.' }
if (-not $branch) { $branch = '(detached HEAD)' }
$commit = Get-SessionGitHead -ProjectPath $ProjectPath
$date = Get-Date -Format 'yyyy-MM-dd'
$id = [Guid]::NewGuid().ToString('N')
$slug = ($Topic -replace '[^a-zA-Z0-9_-]', '-').Trim('-')
if (-not $slug) { $slug = 'work' }
if ($slug.Length -gt 48) { $slug = $slug.Substring(0, 48) }
$file = Join-Path $directory.FullName "$date-$id-$slug.md"
$content = @"
# Session - $date $Topic

Agent: $Agent
Session: $id
Branch: $branch
Initial commit: $commit

## Objective

[Fill in]

## Work completed

[In progress]
"@

$stream = [IO.File]::Open($file, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write)
try {
    $bytes = [Text.Encoding]::UTF8.GetBytes($content + [Environment]::NewLine)
    $stream.Write($bytes, 0, $bytes.Length)
} finally {
    $stream.Dispose()
}
Write-Output $file
