# Instalação e validação

Na raiz da base, com Git e PowerShell disponíveis:

```powershell
$project = 'C:/caminho/do/projeto'
./scripts/bootstrap-ai-project.ps1 -ProjectPath $project -ProjectName 'Exemplo'
./scripts/install-endsession.ps1 -ProjectPath $project
./automations/validate-context.ps1 -ProjectPath $project
./scripts/install-endsession.ps1 -ProjectPath $project -Check
```

Se o projeto já tem `.ai`, revise a estrutura antes de usar `-BackupExisting`. Esse modo copia o contexto para o diretório temporário local e preenche somente arquivos ausentes. Revise também os pontos de entrada `AGENTS.md` e `CLAUDE.md` preexistentes. Use `-WorkspacePath` apenas quando quiser referenciar os padrões de outra base.

O instalador preserva variantes existentes. `-Check` relata arquivos ausentes ou divergentes sem escrever. Use `-Force` apenas depois de revisar as diferenças. Instalações novas usam `.agents/skills/` como fonte da skill do Codex e `.claude/commands/` para os comandos do Claude Code. Uma cópia antiga em `.codex/skills/`, se presente, entra na checagem.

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
