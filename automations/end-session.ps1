[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$ProjectPath,
    [Parameter(Mandatory)][string]$SessionFile
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'session-path.ps1')
$directory = Get-SessionDirectory -ProjectPath $ProjectPath
$file = Get-Item -LiteralPath $SessionFile -Force
$pathComparison = [StringComparison]::Ordinal
if ([IO.Path]::DirectorySeparatorChar -eq '\') { $pathComparison = [StringComparison]::OrdinalIgnoreCase }
if ($file.PSIsContainer -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
    $file.Extension -ne '.md' -or $file.Name -eq 'README.md' -or
    -not [string]::Equals($file.DirectoryName, $directory.FullName, $pathComparison)) {
    throw 'SessionFile must be a regular Markdown session file directly under the project .ai/sessions directory.'
}

$commit = Get-SessionGitHead -ProjectPath $ProjectPath
$stamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz'
# Keep the check and append under the same exclusive handle.
$stream = [IO.File]::Open($file.FullName, [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
try {
    $reader = [IO.StreamReader]::new($stream, [Text.Encoding]::UTF8, $true, 1024, $true)
    try {
        $content = $reader.ReadToEnd()
        $encoding = $reader.CurrentEncoding
    } finally {
        $reader.Dispose()
    }
    if ($content -match '(?m)^## Encerramento[ \t]*\r?$') {
        Write-Output "Session already closed: $($file.FullName)"
        return
    }
    $newline = [Environment]::NewLine
    $block = @('', '', '## Encerramento', '', "Horario: $stamp", "HEAD no encerramento: $commit", '') -join $newline
    $bytes = $encoding.GetBytes($block)
    $stream.Write($bytes, 0, $bytes.Length)
} finally {
    $stream.Dispose()
}
Write-Output "Session closed: $($file.FullName)"
