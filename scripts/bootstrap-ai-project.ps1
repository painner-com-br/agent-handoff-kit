[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ProjectPath,

    [Parameter(Mandatory = $true)]
    [string]$ProjectName,

    [string]$WorkspacePath,

    [switch]$BackupExisting
)

$ErrorActionPreference = "Stop"

$resolvedProject = (Resolve-Path -LiteralPath $ProjectPath).Path
$aiPath = Join-Path $resolvedProject ".ai"
$stamp = (Get-Date -Format "yyyyMMdd-HHmmss") + "-" + [Guid]::NewGuid().ToString('N')
$standards = 'Consulte os padrões compartilhados da sua equipe, se aplicável.'
if ($WorkspacePath) { $standards = "Consulte os padrões em $WorkspacePath/standards/." }

if ((Test-Path -LiteralPath $aiPath) -and -not $BackupExisting) {
    throw "O projeto já possui .ai em '$aiPath'. Use -BackupExisting somente após revisar o conteúdo existente."
}

if (Test-Path -LiteralPath $aiPath) {
    $backupPath = Join-Path ([IO.Path]::GetTempPath()) "painner-ai-backup-$stamp"
    Copy-Item -LiteralPath $aiPath -Destination $backupPath -Recurse
    Write-Output "Backup criado: $backupPath"
}

$directories = @("architecture", "handoffs", "sessions", "research", "references", "templates")
New-Item -ItemType Directory -Force -Path $aiPath | Out-Null
$directories | ForEach-Object { New-Item -ItemType Directory -Force -Path (Join-Path $aiPath $_) | Out-Null }

$content = @{
    "README.md" = @"
# AI Workspace — $ProjectName

Contexto específico deste projeto. Leia `AGENTS.md` antes de agir.

- $standards
- Contexto específico: este diretório `.ai`
- Não armazenar segredos, tokens ou dados sensíveis.
- Não duplicar documentação técnica existente; referenciar a fonte canônica.
"@
    "INDEX.md" = @"
# Índice — $ProjectName

- `AGENTS.md` — instruções para agentes.
- `PROJECT.md` — identidade e escopo.
- `CURRENT_STATE.md` — estado verificado.
- `TASKS.md` — tarefas de contexto.
- `DECISIONS.md` — decisões específicas.
- `NEXT_SESSION.md` — retomada.
- `WORKFLOW.md` — fluxo de trabalho.
- `sessions/` e `handoffs/` — continuidade entre agentes.
"@
    "AGENTS.md" = @"
# Instruções para agentes — $ProjectName

1. Ler este diretório e as instruções existentes do projeto.
2. $standards
3. Preservar Git e arquivos existentes; fazer mudanças pequenas e verificáveis.
4. Solicitar aprovação antes de qualquer recurso com custo financeiro.
5. Não registrar credenciais, tokens, chaves privadas ou dados sensíveis.
6. Atualizar estado, decisões e próximo passo ao encerrar.
"@
    "PROJECT.md" = @"
# Projeto $ProjectName

- Repositório: `[A PREENCHER]`
- Responsável: `[A PREENCHER]`
- Objetivo: `[A PREENCHER]`
- Público-alvo: `[A PREENCHER]`
- Stack: `[A PREENCHER]`
- Ambientes: `[A PREENCHER]`

Não preencher por suposição. Confirmar no repositório e com o responsável.
"@
    "CURRENT_STATE.md" = @"
# Estado atual

- Data de inicialização: $(Get-Date -Format "yyyy-MM-dd")
- Branch: [A CONFIRMAR]
- Commit: [A CONFIRMAR]
- Estado Git: [A CONFIRMAR]
- Proxima revisao: [A PREENCHER]
"@
    "NEXT_SESSION.md" = @"
# Próxima sessão

1. Ler `.ai` e as instruções existentes.
2. Confirmar Git, stack, ambiente e escopo.
3. Escolher uma tarefa pequena e verificável.
4. Registrar estado e próximo passo ao encerrar.
"@
    "TASKS.md" = @"
# Tarefas de contexto

- [ ] Documentar objetivo e escopo.
- [ ] Inventariar stack, serviços e ambientes.
- [ ] Registrar arquitetura atual.
- [ ] Definir critérios de pronto.
"@
    "DECISIONS.md" = @"
# Decisões da camada de IA

Registre aqui somente decisões específicas do projeto que não pertençam aos padrões globais.
"@
    "KNOWN_ISSUES.md" = @"
# Problemas conhecidos

- [ ] Revisar e preencher após a primeira inspeção.
"@
    "CHANGELOG_AI.md" = @"
# Changelog AI

## $(Get-Date -Format "yyyy-MM-dd")

- Criada a estrutura `.ai` agnóstica para agentes.
- Nenhum arquivo de código foi alterado por este bootstrap.
"@
    "WORKFLOW.md" = @"
# Fluxo de trabalho

1. Ler `.ai`, instruções do projeto e padrões globais.
2. Inspecionar Git antes de editar.
3. Fazer mudanças pequenas e validar proporcionalmente ao risco.
4. Registrar decisões, estado e próximo passo.
"@
}

foreach ($entry in $content.GetEnumerator()) {
    $target = Join-Path $aiPath $entry.Key
    if (-not (Test-Path -LiteralPath $target)) {
        Set-Content -LiteralPath $target -Value $entry.Value -Encoding utf8
    }
}

@("architecture", "handoffs", "sessions", "research", "references", "templates") | ForEach-Object {
    $readme = Join-Path (Join-Path $aiPath $_) "README.md"
    if (-not (Test-Path -LiteralPath $readme)) {
        Set-Content -LiteralPath $readme -Value "# $_`n`nContexto de $ProjectName." -Encoding utf8
    }
}

$entries = @{
    'AGENTS.md' = '# AI Workspace' + "`n`n" +
        'Leia .ai/AGENTS.md, .ai/INDEX.md, .ai/CURRENT_STATE.md, .ai/TASKS.md e .ai/NEXT_SESSION.md.'
    'CLAUDE.md' = '# AI Workspace' + "`n`n" +
        'Leia AGENTS.md na raiz e siga o roteiro de contexto em .ai/.'
}
foreach ($entry in $entries.GetEnumerator()) {
    $target = Join-Path $resolvedProject $entry.Key
    if (-not (Test-Path -LiteralPath $target)) {
        Set-Content -LiteralPath $target -Value $entry.Value -Encoding utf8
    }
}

& (Join-Path $PSScriptRoot '../automations/validate-context.ps1') -ProjectPath $resolvedProject | Out-Null

Write-Output "Estrutura .ai criada em: $aiPath"
Write-Output "If AGENTS.md or CLAUDE.md already existed, review their links to the new context."
Write-Output "Revise placeholders antes de iniciar implementação."
