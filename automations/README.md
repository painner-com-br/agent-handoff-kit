# Automations

`validate-context.ps1` verifica arquivos obrigatórios, conteúdo não vazio e diretórios. Não avalia atualidade ou exatidão do contexto.

`show-context.ps1 -ProjectPath <projeto>` exibe localmente o estado Git e até 16 KiB de cada um dos arquivos `PROJECT.md`, `CURRENT_STATE.md`, `TASKS.md` e `NEXT_SESSION.md`. O helper sinaliza arquivos ausentes, não segue links simbólicos nesses arquivos e roda sem chamar um modelo. Mantenha os quatro arquivos livres de dados que não devam aparecer no terminal.

`start-session.ps1` cria um novo registro por chamada e retorna seu caminho. `end-session.ps1` recebe esse caminho, registra data e HEAD uma vez e recusa arquivos fora de `.ai/sessions/`. Ambos exigem a raiz da cópia Git, inclusive antes do primeiro commit. Nenhum helper executa commit ou push. Consulte [o protocolo de encerramento](ENDSESSION.md).
