. (Join-Path $PSScriptRoot 'project-path.ps1')

function Get-SessionDirectory {
    param([string]$ProjectPath)

    $root = Get-AhkProjectDirectory -ProjectPath $ProjectPath
    $pathError = 'ProjectPath must be the root of a Git working tree.'
    try {
        $gitState = @(git --no-optional-locks -C $root.FullName rev-parse --is-inside-work-tree --show-prefix 2>$null)
    } catch {
        throw $pathError
    }
    # Git returns an empty prefix at the checkout root, even with an aliased ancestor path.
    if ($LASTEXITCODE -ne 0 -or -not $gitState.Count -or $gitState[0] -cne 'true' -or
        ($gitState.Count -gt 1 -and $gitState[1])) { throw $pathError }

    $path = Get-AhkChildPath -Root $root -RelativePath '.ai/sessions' -Directory
    Get-Item -LiteralPath $path -Force -ErrorAction Stop
}

function Get-SessionGitHead {
    param([string]$ProjectPath)

    $commit = git -C $ProjectPath rev-parse --verify --quiet HEAD
    switch ($LASTEXITCODE) {
        0 { return $commit }
        1 { return '(no commits yet)' }
        default { throw 'Could not read Git HEAD.' }
    }
}
