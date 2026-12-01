$ErrorActionPreference = 'Stop'
$base = Split-Path -Parent $PSScriptRoot
$bootstrap = Join-Path $base 'scripts/bootstrap-ai-project.ps1'
$install = Join-Path $base 'scripts/install-endsession.ps1'
$validate = Join-Path $base 'automations/validate-context.ps1'
$showContext = Join-Path $base 'automations/show-context.ps1'
$start = Join-Path $base 'automations/start-session.ps1'
$end = Join-Path $base 'automations/end-session.ps1'
$temp = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd([IO.Path]::DirectorySeparatorChar)
$project = Join-Path $temp ("painner-smoke-" + [Guid]::NewGuid().ToString('N'))

function Assert-True($condition, [string]$message) {
    if (-not $condition) { throw $message }
}
function Assert-Rejected([scriptblock]$operation, [string]$pattern) {
    try { & $operation | Out-Null } catch {
        if ($_.Exception.Message -like $pattern) { return }
        throw
    }
    throw "Expected failure: $pattern"
}

$null = New-Item -ItemType Directory -Path $project
$backup = $null
$jobs = @()
$directoryLinks = @()
try {
    git -C $project init --quiet
    Assert-True ($LASTEXITCODE -eq 0) 'Could not initialize fixture.'
    $example = Join-Path $base 'examples/tiny-inventory'
    & $validate -ProjectPath $example
    $profile = Get-Content -LiteralPath (Join-Path $example '.ai/PROJECT.md') -Raw -Encoding UTF8
    Assert-True (-not [string]::IsNullOrWhiteSpace($profile)) 'Example project overview is empty.'
    $exampleIndex = Get-Content -LiteralPath (Join-Path $example '.ai/INDEX.md') -Raw -Encoding UTF8
    Assert-True ($exampleIndex -match '\]\(PROJECT\.md\)') 'Example index must link its project overview.'
    $exampleReport = @(& $showContext -ProjectPath $example) -join "`n"
    Assert-True ($exampleReport -match '--- \.ai/PROJECT\.md ---') 'Project overview was not in the local report.'
    & $bootstrap -ProjectPath $project -ProjectName Example | Out-Null
    & $validate -ProjectPath $project
    Assert-True (Test-Path -LiteralPath "$project/AGENTS.md") 'Missing AGENTS.md.'
    Assert-True (Test-Path -LiteralPath "$project/CLAUDE.md") 'Missing CLAUDE.md.'
    Assert-Rejected { & $install -ProjectPath $project -Check } '*Missing or divergent adapters*'
    & $install -ProjectPath $project | Out-Null
    & $install -ProjectPath $project -Check
    $adapter = Join-Path $project '.claude/commands/startsession.md'
    Set-Content -LiteralPath $adapter -Value 'Local command'
    & $install -ProjectPath $project | Out-Null
    Assert-True ((Get-Content -LiteralPath $adapter) -eq 'Local command') 'Installer lost local variant.'
    Assert-Rejected { & $install -ProjectPath $project -Check } '*Missing or divergent adapters*'
    & $install -ProjectPath $project -Force | Out-Null
    & $install -ProjectPath $project -Check

    $first = & $start -ProjectPath $project -Agent pioneer -Topic 'same topic'
    Assert-True ((Get-Content -LiteralPath $first -Raw) -match 'no commits yet') 'Missing unborn HEAD.'
    & $end -ProjectPath $project -SessionFile $first | Out-Null
    $closed = Get-Content -LiteralPath $first -Raw
    & $end -ProjectPath $project -SessionFile $first | Out-Null
    Assert-True ($closed -ceq (Get-Content -LiteralPath $first -Raw)) 'Repeated close altered file.'
    Assert-True ([regex]::Matches($closed, '(?m)^## Encerramento').Count -eq 1) 'Incorrect close count.'
    $index = Join-Path $project '.ai/INDEX.md'
    $originalIndex = Get-Content -LiteralPath $index -Raw
    Assert-Rejected { & $end -ProjectPath $project -SessionFile $index } '*must be a regular Markdown session*'
    Assert-True ($originalIndex -ceq (Get-Content -LiteralPath $index -Raw)) 'Index was modified.'

    git -C $project -c user.name=Fixture -c user.email=fixture@example.invalid commit --quiet --allow-empty -m fixture
    Assert-True ($LASTEXITCODE -eq 0) 'Could not commit fixture.'
    $head = git -C $project rev-parse HEAD
    $nested = Join-Path $project 'nested-project'
    $null = New-Item -ItemType Directory -Path $nested
    & $bootstrap -ProjectPath $nested -ProjectName Nested | Out-Null
    Assert-Rejected { & $start -ProjectPath $nested } '*root of a Git working tree*'
    Assert-True (@(Get-ChildItem -LiteralPath "$nested/.ai/sessions" -Filter '*.md').Count -eq 1) 'Nested start wrote a session.'
    $nestedSession = Join-Path $nested '.ai/sessions/existing.md'
    Set-Content -LiteralPath $nestedSession -Value 'Open session'
    Assert-Rejected { & $end -ProjectPath $nested -SessionFile $nestedSession } '*root of a Git working tree*'
    Assert-True ((Get-Content -LiteralPath $nestedSession) -ceq 'Open session') 'Nested close changed the session.'

    $outside = Join-Path $project 'outside-selected-project'
    $linkedProject = Join-Path $project 'linked-project'
    $null = New-Item -ItemType Directory -Path $outside,$linkedProject
    $runningOnWindows = [IO.Path]::DirectorySeparatorChar -eq '\'
    $linkType = if ($runningOnWindows) { 'Junction' } else { 'SymbolicLink' }
    $adapterLink = Join-Path $linkedProject '.claude'
    $null = New-Item -ItemType $linkType -Path $adapterLink -Target $outside
    $directoryLinks += $adapterLink
    Assert-Rejected { & $install -ProjectPath $linkedProject } '*Linked path is not allowed*'
    Assert-Rejected { & $install -ProjectPath $linkedProject -Force } '*Linked path is not allowed*'
    Assert-Rejected { & $install -ProjectPath $linkedProject -Check } '*Linked path is not allowed*'
    Assert-True (-not (Test-Path -LiteralPath "$outside/commands") -and -not (Test-Path -LiteralPath "$linkedProject/.agents")) 'Installer wrote before checking all targets.'

    $contextLink = Join-Path $linkedProject '.ai'
    $null = New-Item -ItemType $linkType -Path $contextLink -Target $outside
    $directoryLinks += $contextLink
    Assert-Rejected { & $bootstrap -ProjectPath $linkedProject -ProjectName Linked -BackupExisting } '*Linked path is not allowed*'
    Assert-True (@(Get-ChildItem -LiteralPath $outside -Force).Count -eq 0) 'Bootstrap wrote through a linked context.'
    Assert-True (-not (Test-Path -LiteralPath "$linkedProject/AGENTS.md")) 'Bootstrap wrote before checking destinations.'

    $backupLink = Join-Path $nested '.ai/other-linked-directory'
    $null = New-Item -ItemType $linkType -Path $backupLink -Target $outside
    $directoryLinks += $backupLink
    Assert-Rejected { & $bootstrap -ProjectPath $nested -ProjectName Nested -BackupExisting } '*Linked path is not allowed*'

    $sentinel = Join-Path $outside 'sentinel.md'
    Set-Content -LiteralPath $sentinel -Value 'External fixture content'
    $null = New-Item -ItemType Directory -Path "$nested/.claude/commands"
    $null = New-Item -ItemType HardLink -Path "$nested/.claude/commands/startsession.md" -Target $sentinel
    Assert-Rejected { & $install -ProjectPath $nested -Force } '*Linked path is not allowed*'
    Assert-True ((Get-Content -LiteralPath $sentinel) -ceq 'External fixture content') 'Installer overwrote a hard-linked file.'

    $hardLinkedSession = Join-Path $project '.ai/sessions/linked.md'
    $null = New-Item -ItemType HardLink -Path $hardLinkedSession -Target $sentinel
    Assert-Rejected { & $end -ProjectPath $project -SessionFile $hardLinkedSession } '*Linked path is not allowed*'
    Assert-True ((Get-Content -LiteralPath $sentinel) -ceq 'External fixture content') 'Session close changed a hard-linked file.'
    Remove-Item -LiteralPath $hardLinkedSession
    $outsideContext = Join-Path $project 'private-data.csv'
    Set-Content -LiteralPath $outsideContext -Value 'out-of-context-pilot-canary'
    $dataHash = git -C $project hash-object --no-filters -- $outsideContext
    Assert-True ($LASTEXITCODE -eq 0) 'Could not hash the unrelated fixture.'
    $before = @(git --no-optional-locks -C $project status --porcelain) -join "`n"
    $report = @(& $showContext -ProjectPath $project) -join "`n"
    $after = @(git --no-optional-locks -C $project status --porcelain) -join "`n"
    Assert-True ($report -match [regex]::Escape($head)) 'Local report does not identify HEAD.'
    Assert-True ($report -match '\?\? private-data\.csv') 'Local report does not show untracked changes.'
    Assert-True ($report -notmatch 'out-of-context-pilot-canary') 'Local report included unrelated file contents.'
    $afterHash = git -C $project hash-object --no-filters -- $outsideContext
    Assert-True ($LASTEXITCODE -eq 0 -and $before -ceq $after -and $dataHash -ceq $afterHash) 'Local report modified the checkout.'
    foreach ($agent in @('one', 'two', 'three', 'four')) {
        $jobs += Start-Job -ArgumentList $start, $project, $agent -ScriptBlock {
            param($helper, $path, $name)
            & $helper -ProjectPath $path -Agent $name -Topic 'same topic'
        }
    }
    $paths = @($jobs | Receive-Job -Wait -ErrorAction Stop)
    Assert-True (@($paths | Sort-Object -Unique).Count -eq 4) 'Concurrent starts overwrote a session.'
    foreach ($path in $paths) {
        Assert-True ((Get-Content -LiteralPath $path -Raw) -match $head) 'Session missed current HEAD.'
    }

    Set-Content -LiteralPath $index -Value 'Local project index'
    Set-Content -LiteralPath "$project/AGENTS.md" -Value 'Local agent instructions'
    Remove-Item -LiteralPath "$project/.ai/NEXT_SESSION.md"
    $report = @(& $showContext -ProjectPath $project) -join "`n"
    Assert-True ($report -match '(?m)--- \.ai/NEXT_SESSION\.md ---\r?\n\[missing\]') 'Local report did not identify missing context.'
    if ([IO.Path]::DirectorySeparatorChar -ne '\') {
        $link = Join-Path $project '.ai/NEXT_SESSION.md'
        $null = New-Item -ItemType SymbolicLink -Path $link -Target $outsideContext
        $report = @(& $showContext -ProjectPath $project) -join "`n"
        Assert-True ($report -match '\[skipped: expected a regular file\]' -and $report -notmatch 'out-of-context-pilot-canary') 'Local report followed a symbolic link.'
        Remove-Item -LiteralPath $link
    }
    Set-Content -LiteralPath "$project/.ai/PROJECT.md" -Value (('a' * 16384) + 'tail-canary') -Encoding UTF8
    $report = @(& $showContext -ProjectPath $project) -join "`n"
    Assert-True ($report -match '\[truncated at 16 KiB\]' -and $report -notmatch 'tail-canary') 'Local report exceeded its per-file limit.'
    $output = @(& $bootstrap -ProjectPath $project -ProjectName Example -BackupExisting)
    $backup = ($output | Where-Object { $_ -like 'Backup criado:*' }) -replace '^Backup criado: ', ''
    Assert-True (Test-Path -LiteralPath "$backup/INDEX.md") 'Bootstrap did not create backup.'
    if ($runningOnWindows) {
        $sections = [Security.AccessControl.AccessControlSections]::Access
        $backupFile = Join-Path $backup 'INDEX.md'
        if ($PSVersionTable.PSEdition -eq 'Desktop') {
            $acl = [IO.Directory]::GetAccessControl($backup, $sections)
            $fileAcl = [IO.File]::GetAccessControl($backupFile, $sections)
        } else {
            $acl = [IO.FileSystemAclExtensions]::GetAccessControl([IO.DirectoryInfo]::new($backup), $sections)
            $fileAcl = [IO.FileSystemAclExtensions]::GetAccessControl([IO.FileInfo]::new($backupFile), $sections)
        }
        $account = [Security.Principal.WindowsIdentity]::GetCurrent()
        try {
            $rules = @($acl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier]))
            Assert-True ($acl.AreAccessRulesProtected -and $rules.Count -eq 1 -and $rules[0].IdentityReference -eq $account.User) 'Backup ACL grants access beyond the current account.'
            $fileRules = @($fileAcl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier]))
            Assert-True ($fileRules.Count -eq 1 -and $fileRules[0].IdentityReference -eq $account.User) 'Backup file ACL grants access beyond the current account.'
        } finally { $account.Dispose() }
    } elseif ($IsLinux) {
        Assert-True ((stat -c %a $backup) -ceq '700') 'Backup directory is not private on Linux.'
    }
    Assert-True ((Get-Content -LiteralPath $index) -eq 'Local project index') 'Bootstrap overwrote index.'
    Assert-True ((Get-Content -LiteralPath "$project/AGENTS.md") -eq 'Local agent instructions') 'Bootstrap overwrote AGENTS.md.'
    & $validate -ProjectPath $project
    Set-Content -LiteralPath "$project/.ai/NEXT_SESSION.md" -Value '   '
    Assert-Rejected { & $validate -ProjectPath $project } '*Empty context file: NEXT_SESSION.md*'
} finally {
    if ($jobs.Count) { $jobs | Remove-Job -Force }
    foreach ($link in $directoryLinks) {
        if (Test-Path -LiteralPath $link) {
            $item = Get-Item -LiteralPath $link -Force
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                if ($runningOnWindows) { [IO.Directory]::Delete($item.FullName) }
                else { Remove-Item -LiteralPath $item.FullName -Force }
            }
        }
    }
    foreach ($path in @($project, $backup)) {
        if ($path -and (Test-Path -LiteralPath $path -PathType Container)) {
            $resolved = (Get-Item -LiteralPath $path).FullName
            if ((Split-Path -Parent $resolved) -eq $temp -and
                (Split-Path -Leaf $resolved) -match '^painner-(smoke-|ai-backup-)[0-9A-Za-z-]+$') {
                Remove-Item -LiteralPath $resolved -Recurse -Force
            }
        }
    }
}
Write-Output 'Context smoke tests passed.'
