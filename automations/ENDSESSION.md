# Comando `/endsession`

O comando encerra ou pausa uma sessão e registra o contexto local. Commit e push dependem de solicitação explícita.

## Quando acionar

Se o cliente mostrar a cota restante do modelo em uso, acione o encerramento por volta de **10%** e use **8%** como limite para começar. Antecipe o comando em sessões com muitas mudanças, decisões ou validações. Se a cota já estiver baixa, registre primeiro o estado atual, o que foi validado e o próximo passo seguro.

## Codex

Ative a skill `endsession` pela interface de skills ou referencie-a com `$endsession`. A skill de projeto fica em `.agents/skills/endsession/SKILL.md`. `/endsession` não é um comando arbitrário nativo garantido no Codex.

## Claude Code

Use `scripts/install-endsession.ps1` para instalar os comandos e a skill compartilhada no projeto. `/startsession` pede um diagnóstico de retomada e mantém a tarefa pendente. As permissões do Claude Code determinam os arquivos acessíveis. Para uma inspeção local sem modelo, use `show-context.ps1`.

## Fallback universal

Envie:

> Execute o protocolo definido em `.agents/skills/endsession/SKILL.md` e deixe o projeto pronto para outro agente.

O protocolo registra a memória em `.ai`. Identifique a sessão da tarefa por caminho ou ID. Quando houver trabalho paralelo, use branches ou worktrees separadas e reconcilie os arquivos de estado ao integrar.
