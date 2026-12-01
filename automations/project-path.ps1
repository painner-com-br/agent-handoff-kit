function Get-AhkItemIfPresent {
    param([string]$Path)

    try {
        Get-Item -LiteralPath $Path -Force -ErrorAction Stop
    } catch [System.Management.Automation.ItemNotFoundException] {
        return $null
    }
}

function Assert-AhkUnlinkedItem {
    param([System.IO.FileSystemInfo]$Item)

    if (($Item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $Item.LinkType -eq 'HardLink') {
        throw "Linked path is not allowed: $($Item.FullName)"
    }
}

function Get-AhkProjectDirectory {
    param([string]$ProjectPath)

    $root = Get-Item -LiteralPath $ProjectPath -Force -ErrorAction Stop
    if (-not $root.PSIsContainer -or $root.PSProvider.Name -ne 'FileSystem') {
        throw 'ProjectPath must be a filesystem directory.'
    }
    Assert-AhkUnlinkedItem -Item $root
    return $root
}

function Get-AhkChildPath {
    param(
        [IO.DirectoryInfo]$Root,
        [string]$RelativePath,
        [switch]$Directory
    )

    $parts = $RelativePath -split '[/\\]'
    if ([IO.Path]::IsPathRooted($RelativePath) -or
        @($parts | Where-Object { $_ -in @('', '.', '..') -or $_.Contains(':') }).Count) {
        throw "Expected a relative project path: $RelativePath"
    }

    $path = $Root.FullName
    for ($index = 0; $index -lt $parts.Count; $index++) {
        $path = Join-Path $path $parts[$index]
        $item = Get-AhkItemIfPresent -Path $path
        if ($item) {
            Assert-AhkUnlinkedItem -Item $item
            $expectDirectory = $Directory -or $index -lt ($parts.Count - 1)
            if ($item.PSIsContainer -ne $expectDirectory) {
                throw "Unexpected file or directory type: $path"
            }
        }
    }
    return $path
}
