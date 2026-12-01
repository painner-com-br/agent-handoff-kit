# Instalação e validação

O guia cobre Windows, Ubuntu Linux e Ubuntu no WSL 2. Os adaptadores de sessão são para Claude Code e Codex. Na raiz da base, com Git e PowerShell disponíveis:

```powershell
$project = 'C:/caminho/do/projeto'
./scripts/bootstrap-ai-project.ps1 -ProjectPath $project -ProjectName 'Exemplo'
./scripts/install-endsession.ps1 -ProjectPath $project
./automations/validate-context.ps1 -ProjectPath $project
./scripts/install-endsession.ps1 -ProjectPath $project -Check
```

Se o projeto já tem `.ai`, revise a estrutura antes de usar `-BackupExisting`. Esse modo cria uma pasta privada no diretório temporário local antes de copiar o contexto e preenche somente arquivos ausentes no projeto. No Windows, o backup recebe uma regra de acesso para a conta atual. No Linux e no WSL 2, o modo de backup usa `mktemp` para criar a pasta privada. Guarde ou remova o backup local conforme sua política de retenção. Revise também os pontos de entrada `AGENTS.md` e `CLAUDE.md` preexistentes. Use `-WorkspacePath` apenas quando quiser referenciar os padrões de outra base.

O instalador preserva variantes existentes. `-Check` relata arquivos ausentes ou divergentes sem escrever. Use `-Force` apenas depois de revisar as diferenças. A atualização recusa junções e links simbólicos nos caminhos de destino. O bootstrap também recusa links dentro do contexto que será copiado para backup. Instalações novas usam `.agents/skills/` como fonte da skill do Codex e `.claude/commands/` para os comandos do Claude Code. Uma cópia antiga em `.codex/skills/`, se presente, entra na checagem.

Para abrir e encerrar um registro diretamente:

```powershell
$session = ./automations/start-session.ps1 -ProjectPath $project -Agent codex -Topic 'Exemplo'
# Preencha o registro e atualize o contexto do projeto antes de encerrar.
./automations/end-session.ps1 -ProjectPath $project -SessionFile $session
```

Verificação da base e do ciclo em um repositório Git fictício:

```powershell
./tests/context-smoke.ps1
```

Veja [o protocolo de encerramento](../automations/ENDSESSION.md) para a divisão de responsabilidades entre agente e scripts.
