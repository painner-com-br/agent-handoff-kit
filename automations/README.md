# Automations

`validate-context.ps1` verifica arquivos obrigatórios, conteúdo não vazio e diretórios. Não avalia atualidade ou exatidão do contexto.

`start-session.ps1` cria um novo registro por chamada e retorna seu caminho. `end-session.ps1` recebe esse caminho, registra data e HEAD uma vez e recusa arquivos fora de `.ai/sessions/`. Nenhum helper executa commit ou push. Consulte [o protocolo de encerramento](ENDSESSION.md).
