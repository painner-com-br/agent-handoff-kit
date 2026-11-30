# Comando `/endsession`

O comando encerra ou pausa uma sessão e registra o contexto local. Commit e push dependem de solicitação explícita.

## Codex

Ative a skill `endsession` pela interface de skills ou referencie-a com `$endsession`. A skill de projeto fica em `.agents/skills/endsession/SKILL.md`. `/endsession` não é um comando arbitrário nativo garantido no Codex.

## Claude Code

Use `scripts/install-endsession.ps1` para instalar os comandos e a skill compartilhada no projeto. `/startsession` pede um diagnóstico de retomada e mantém a tarefa pendente. As permissões do Claude Code determinam os arquivos acessíveis. Para uma inspeção local sem modelo, use `show-context.ps1`.

## Fallback universal

Envie:

> Execute o protocolo definido em `.agents/skills/endsession/SKILL.md` e deixe o projeto pronto para outro agente.

O protocolo registra a memória em `.ai`. Identifique a sessão da tarefa por caminho ou ID. Quando houver trabalho paralelo, use branches ou worktrees separadas e reconcilie os arquivos de estado ao integrar.
