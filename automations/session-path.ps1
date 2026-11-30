function Get-SessionDirectory {
    param([string]$ProjectPath)

    $root = Get-Item -LiteralPath $ProjectPath -Force -ErrorAction Stop
    if (-not $root.PSIsContainer -or $root.PSProvider.Name -ne 'FileSystem') {
        throw 'ProjectPath must be a filesystem directory.'
    }

    $directory = $root
    foreach ($name in @('.ai', 'sessions')) {
        $directory = Get-Item -LiteralPath (Join-Path $directory.FullName $name) -Force -ErrorAction Stop
        if (-not $directory.PSIsContainer -or ($directory.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "Expected a regular directory: $($directory.FullName)"
        }
    }
    return $directory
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
