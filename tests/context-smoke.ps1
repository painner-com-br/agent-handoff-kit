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
    Assert-True ((Get-Content -LiteralPath $index) -eq 'Local project index') 'Bootstrap overwrote index.'
    Assert-True ((Get-Content -LiteralPath "$project/AGENTS.md") -eq 'Local agent instructions') 'Bootstrap overwrote AGENTS.md.'
    & $validate -ProjectPath $project
    Set-Content -LiteralPath "$project/.ai/NEXT_SESSION.md" -Value '   '
    Assert-Rejected { & $validate -ProjectPath $project } '*Empty context file: NEXT_SESSION.md*'
    Write-Output 'Context smoke tests passed.'
} finally {
    if ($jobs.Count) { $jobs | Remove-Job -Force }
    foreach ($path in @($project, $backup)) {
        if ($path -and (Test-Path -LiteralPath $path -PathType Container)) {
            $resolved = (Get-Item -LiteralPath $path).FullName
            if ((Split-Path -Parent $resolved) -eq $temp -and
                (Split-Path -Leaf $resolved) -match '^painner-(smoke-|ai-backup-)[0-9a-f-]+$') {
                Remove-Item -LiteralPath $resolved -Recurse -Force
            }
        }
    }
}
