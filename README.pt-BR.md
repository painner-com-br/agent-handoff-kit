# Agent Handoff Kit

[English](README.md)

Retome uma tarefa em um novo chat de IA usando registros versionados junto ao código. O kit reúne uma estrutura Markdown, scripts de sessão e instruções para Codex e Claude Code.

## Instalação

Na raiz do kit, com Git e PowerShell disponíveis, aponte para um repositório Git local:

```powershell
$project = Resolve-Path '../meu-projeto'
./scripts/bootstrap-ai-project.ps1 -ProjectPath $project -ProjectName 'Meu Projeto'
./scripts/install-endsession.ps1 -ProjectPath $project
./automations/validate-context.ps1 -ProjectPath $project
```

Preencha os campos pendentes com fatos do projeto. Se já existir `.ai/`, consulte o [guia de instalação e atualização](scripts/README.md) antes de executar. Se já existirem `AGENTS.md` ou `CLAUDE.md`, revise seus apontamentos para o contexto compartilhado.

## Primeiro handoff

1. Confira as pendências localmente com `./automations/show-context.ps1 -ProjectPath $project`. Ele mostra o estado do Git e quatro arquivos de contexto sem chamar um modelo. Para um resumo assistido no Claude Code, use `/startsession`. No Codex, peça ao agente para ler as instruções do projeto e partir de `.ai/NEXT_SESSION.md`.
2. Ao pausar a tarefa, use `$endsession` no Codex ou `/endsession` no Claude Code e peça um handoff se outro agente for continuar. Revise o registro.
3. Faça commit se precisar levar o contexto para outra cópia do projeto. Em um chat novo, peça ao segundo agente para ler o handoff, conferir o commit de referência e identificar o próximo passo.

Os comandos são acionados explicitamente. Commit e push são ações separadas. Agentes com acesso aos arquivos podem seguir o protocolo manualmente.

O `/startsession` orienta o Claude Code a diagnosticar e parar. As instruções em Markdown orientam o comportamento. O acesso aos arquivos depende das permissões do cliente. Use o diagnóstico local quando quiser inspecionar o contexto sem enviá-lo a um modelo.

Veja o [exemplo fictício](examples/tiny-inventory/README.md) e o [protocolo](automations/ENDSESSION.md). Para testar o kit em um Git temporário, rode `./tests/context-smoke.ps1`.

## Compatibilidade verificada

- **Suíte de scripts:** Windows PowerShell 5.1, PowerShell 7 no Windows e PowerShell 7 no Ubuntu. O teste no Ubuntu também verifica que o diagnóstico local ignora links simbólicos.
- **Piloto de handoff:** Claude Code 2.1.132 → um agente Codex novo em outro clone do repositório fictício. O agente recuperou a tarefa pelo Git, concluiu a implementação e preservou o CSV original.

A suíte valida os scripts e os templates. O piloto valida o handoff nos clientes usados naquele teste. Veja os [critérios de lançamento](docs/release-checklist.md).

## Origem e licença

Criado por **Igor Fernando Camargos Silva**, a partir de um fluxo desenvolvido na Painner. [GitHub](https://github.com/igufernando) · [LinkedIn](https://www.linkedin.com/in/igorfernandocs/)

Licença [BSD Zero Clause](LICENSE).
