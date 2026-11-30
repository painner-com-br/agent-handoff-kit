---
name: endsession
description: Encerra ou pausa uma sessão com registro portátil para outro agente continuar.
---

# End Session

Use esta skill quando o usuário disser `$endsession`, `/endsession`, “encerrar sessão”, “pausar” ou pedir um handoff.

1. Leia `.ai/INDEX.md`, `.ai/CURRENT_STATE.md`, `.ai/TASKS.md`, `.ai/NEXT_SESSION.md`, `.ai/DECISIONS.md` e `.ai/AGENTS.md`.
2. Use a sessão desta tarefa em `.ai/sessions/`. Se nenhuma estiver identificada, crie uma com ID único. Nunca encerre a sessão de outro agente apenas por ser a mais recente.
3. Registre resumo, arquivos alterados, decisões, validações, pendências, riscos e próximos passos.
4. Confira o diff dos arquivos compartilhados antes de editar. Atualize, sem duplicidade, `CURRENT_STATE.md`, `TASKS.md` e `NEXT_SESSION.md`; registre mudanças relevantes em `CHANGELOG_AI.md` e decisões em `DECISIONS.md`. Para trabalhos paralelos, prefira branches ou worktrees separados e reconcilie os resumos ao integrar.
5. Crie um handoff em `.ai/handoffs/` quando outro agente precisar de contexto detalhado.
6. Se o helper estiver disponível, execute `automations/end-session.ps1` da base para anexar horário e HEAD. Sem o helper, registre esses dados na própria sessão uma única vez.
7. Inspecione o estado Git e procure segredos ou arquivos claramente sensíveis. Não inclua tokens, senhas, chaves privadas, `.env` ou credenciais.
8. Faça commit somente quando solicitado. Confira o diff preparado e inclua apenas arquivos da tarefa autorizada.
9. Faça push somente quando solicitado. Confira o upstream e o estado do remoto antes de enviar e verifique o resultado depois.
10. Se houver conflito, branch sem upstream, remoto à frente, segredo suspeito ou falha no push, pare sem forçar nada e registre a pendência no handoff.

O encerramento grava o contexto local. Preserve alterações existentes, inclusive as não rastreadas. Exclua segredos, dados sensíveis, backups privados e arquivos ignorados de qualquer commit.

Responda com a sessão registrada, arquivos atualizados, validações, pendências e próximo passo. Não registre segredos ou dados pessoais sensíveis.
