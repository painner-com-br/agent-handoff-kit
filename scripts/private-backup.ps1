function New-AhkPrivateBackupDirectory {
    $temp = [IO.Path]::GetTempPath()
    if ([IO.Path]::DirectorySeparatorChar -ne '\') {
        # mktemp creates the private directory before any content is written.
        $mktemp = Get-Command mktemp -CommandType Application -ErrorAction Stop | Select-Object -First 1
        $path = & $mktemp.Source -d (Join-Path $temp 'painner-ai-backup-XXXXXXXXXX')
        if ($LASTEXITCODE -ne 0 -or -not $path) { throw 'Could not create a private backup directory.' }
        return $path
    }

    $path = Join-Path $temp ('painner-ai-backup-' + [Guid]::NewGuid().ToString('N'))
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    try {
        $security = [Security.AccessControl.DirectorySecurity]::new()
        $security.SetOwner($identity.User)
        $security.SetAccessRuleProtection($true, $false)
        $inheritance = [Security.AccessControl.InheritanceFlags]::ContainerInherit -bor
            [Security.AccessControl.InheritanceFlags]::ObjectInherit
        $rule = [Security.AccessControl.FileSystemAccessRule]::new(
            $identity.User, [Security.AccessControl.FileSystemRights]::FullControl, $inheritance,
            [Security.AccessControl.PropagationFlags]::None, [Security.AccessControl.AccessControlType]::Allow)
        $security.AddAccessRule($rule)
        if ($PSVersionTable.PSEdition -eq 'Desktop') {
            $directory = [IO.Directory]::CreateDirectory($path, $security)
        } else {
            $directory = [IO.FileSystemAclExtensions]::CreateDirectory($security, $path)
        }
        return $directory.FullName
    } finally {
        $identity.Dispose()
    }
}

function Assert-AhkUnlinkedBackupTree {
    param([IO.DirectoryInfo]$Directory)

    Assert-AhkUnlinkedItem -Item $Directory
    foreach ($item in Get-ChildItem -LiteralPath $Directory.FullName -Force) {
        if ($item.PSIsContainer) { Assert-AhkUnlinkedBackupTree -Directory $item }
        else { Assert-AhkUnlinkedItem -Item $item }
    }
}
