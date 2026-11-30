[CmdletBinding()]
param([Parameter(Mandatory)][string]$ProjectPath)

$ErrorActionPreference = 'Stop'
$root = Get-Item -LiteralPath $ProjectPath -Force
if (-not $root.PSIsContainer -or $root.PSProvider.Name -ne 'FileSystem' -or
    ($root.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
    throw 'ProjectPath must be a regular filesystem directory.'
}

$contextPath = Join-Path $root.FullName '.ai'
$context = Get-Item -LiteralPath $contextPath -Force -ErrorAction SilentlyContinue
if (-not $context -or -not $context.PSIsContainer -or
    ($context.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
    throw 'Expected a regular .ai directory in the project.'
}

function Write-PrintableText([string]$Text) {
    # Keep Markdown line separators and remove control characters from terminal output.
    Write-Output ($Text -replace '[\x00-\x08\x0B\x0C\x0E-\x1F\x7F-\x9F]', '')
}

$git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
$isCheckoutRoot = $false
if ($git) {
    $topLevel = & $git.Source --no-optional-locks -C $root.FullName rev-parse --show-toplevel 2>$null
    if ($LASTEXITCODE -eq 0 -and $topLevel) {
        $comparison = [StringComparison]::Ordinal
        if ([IO.Path]::DirectorySeparatorChar -eq '\') { $comparison = [StringComparison]::OrdinalIgnoreCase }
        $isCheckoutRoot = [string]::Equals([IO.Path]::GetFullPath($topLevel), $root.FullName, $comparison)
    }
}
if ($isCheckoutRoot) {
    $head = & $git.Source --no-optional-locks -C $root.FullName rev-parse --verify --quiet HEAD 2>$null
    if ($LASTEXITCODE -eq 0) { Write-PrintableText "HEAD: $head" }
    else { Write-Output 'HEAD: unavailable (no commit or not a Git checkout)' }
    $status = & $git.Source --no-optional-locks -C $root.FullName -c core.fsmonitor=false status --porcelain=v1 --branch --untracked-files=normal --ignore-submodules=all 2>$null
    if ($LASTEXITCODE -eq 0) { foreach ($line in $status) { Write-PrintableText $line } }
    else { Write-Output 'Git status: unavailable' }
} elseif (-not $git) {
    Write-Output 'Git status: Git executable not found'
} else {
    Write-Output 'Git status: project is not the root of a Git checkout'
}

$maxBytes = 16384
foreach ($name in @('PROJECT.md', 'CURRENT_STATE.md', 'TASKS.md', 'NEXT_SESSION.md')) {
    Write-Output "`n--- .ai/$name ---"
    $file = Get-Item -LiteralPath (Join-Path $context.FullName $name) -Force -ErrorAction SilentlyContinue
    if (-not $file) { Write-Output '[missing]'; continue }
    if ($file.PSIsContainer -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        Write-Output '[skipped: expected a regular file]'
        continue
    }
    # Read a bounded prefix even if another process grows the file while it is open.
    $stream = [IO.File]::OpenRead($file.FullName)
    try {
        $count = [int][Math]::Min($stream.Length, $maxBytes)
        $buffer = [byte[]]::new($count)
        $offset = 0
        while ($offset -lt $count) {
            $read = $stream.Read($buffer, $offset, $count - $offset)
            if ($read -eq 0) { break }
            $offset += $read
        }
        $content = [Text.Encoding]::UTF8.GetString($buffer, 0, $offset).TrimStart([char]0xFEFF)
        Write-PrintableText $content
        if ($stream.Length -gt $maxBytes) { Write-Output '[truncated at 16 KiB]' }
    } finally {
        $stream.Dispose()
    }
}
