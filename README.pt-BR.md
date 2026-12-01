# Agent Handoff Kit

[Read in English](README.md)

Retome uma tarefa em outra sessão de IA usando arquivos Markdown versionados junto ao código. Uma pessoa ou agente registra o que mudou, o que foi validado e o que vem a seguir. A próxima sessão lê esses registros na cópia Git do projeto.

## Que problema o kit resolve?

Imagine que você combina como um relatório de estoque deve funcionar em um chat e abre outro para implementar. O próximo agente consegue ver o CSV, mas as decisões ficaram no primeiro chat: exibir as linhas em ordem alfabética, manter o CSV original intacto e conferir a saída exata. Você precisa explicar a tarefa de novo, e um detalhe esquecido pode fazer o agente reordenar o arquivo de origem.

No [piloto do Tiny Inventory](examples/tiny-inventory/README.md), o Claude Code salvou essas decisões e a tarefa pendente em um handoff dentro de `.ai/`. O handoff entrou em um commit Git. Em outro clone, um agente Codex novo leu o registro, implementou a exibição e verificou que o CSV original continuava idêntico, byte a byte.

A linha do tempo abaixo ilustra uma sessão de manhã. Os horários são exemplos, e a pessoa responsável digita os comandos no chat.

```mermaid
sequenceDiagram
    participant M as Pessoa responsável
    participant A as Claude Code
    participant R as .ai/ e Git
    participant B as Codex

    M->>A: 09:00 · Abra com /startsession
    A-->>M: Informa o estado do Git e a tarefa pendente
    M->>A: 09:05 · Defina o relatório de estoque
    A-->>M: Exibir em ordem alfabética e preservar o CSV
    M->>A: 09:20 · Encerre com /endsession
    A->>R: Salva sessão, handoff e próximo passo em .ai/
    M->>R: 09:22 · Revise os registros e execute git commit
    M->>B: 09:30 · Retome no segundo clone
    B->>R: Lê o handoff versionado
    B-->>M: 09:45 · Confirma a saída e o hash do CSV
```

No novo chat, peça ao agente para confirmar **o que está pendente, o que já foi verificado e qual é o próximo passo**. Se fizer outra pausa no Codex, use `$endsession` para registrar o novo resultado.

## Requisitos

**Escopo validado:** Claude Code e Codex. Os scripts foram testados em Windows e Ubuntu Linux, incluindo Ubuntu no WSL 2. O piloto de handoff entre os dois clientes foi realizado no Windows.

- Git 2.28 ou superior para os comandos deste guia.
- Windows PowerShell 5.1 ou PowerShell 7 no Windows. No Linux e no WSL 2, use PowerShell 7 (`pwsh`).
- Um projeto Git local para instalar o kit. Para aprender o fluxo primeiro, use o exemplo fictício abaixo.
- Codex ou Claude Code se quiser usar os comandos opcionais de agente. Os scripts PowerShell funcionam de forma independente.

### Abra o terminal correto

**Windows:** Abra o Windows PowerShell 5.1 ou o PowerShell 7 e comece pela etapa 1.

**Linux ou WSL 2:** Instale o Git pelo gerenciador de pacotes e o [PowerShell 7 para sua distribuição](https://learn.microsoft.com/pt-br/powershell/scripting/install/linux-overview). No Ubuntu ou Debian, se o Git estiver ausente, execute `sudo apt update` e depois `sudo apt install git`.

No Windows com WSL, siga o [guia de instalação do WSL](https://learn.microsoft.com/pt-br/windows/wsl/install) se precisar. Rode `wsl --list --verbose` no terminal do Windows para ver as distribuições e entre no Ubuntu com `wsl -d Ubuntu` (ajuste para o nome da lista). Use as ferramentas instaladas **dentro dessa distribuição**. Guarde as cópias Git no sistema de arquivos Linux, por exemplo em `~/projects`. [Orientação sobre arquivos no WSL](https://learn.microsoft.com/pt-br/windows/wsl/filesystems)

No terminal Linux ou WSL (Bash):

```bash
git --version
pwsh --version
mkdir -p "$HOME/projects"
cd "$HOME/projects"
pwsh
```

Quando o PowerShell abrir, siga a etapa 1 abaixo. Para usar os agentes pelo terminal, siga os guias de instalação do [Claude Code](https://code.claude.com/docs/en/overview#get-started) e do [Codex CLI](https://developers.openai.com/codex/cli) para seu ambiente. No WSL, inicie os clientes na cópia Linux com os comandos `claude` e `codex` daquela distribuição.

## 1. Experimente com o projeto fictício

No PowerShell, abra a pasta onde quer guardar o kit e execute:

```powershell
git clone https://github.com/painner-com-br/agent-handoff-kit.git
Set-Location agent-handoff-kit
$kit = (Get-Location).Path

$demo = Join-Path ([IO.Path]::GetTempPath()) ("tiny-inventory-" + [guid]::NewGuid().ToString('N'))
Copy-Item -LiteralPath (Join-Path $kit 'examples/tiny-inventory') -Destination $demo -Recurse
git -C $demo init --initial-branch=main
& (Join-Path $kit 'scripts/install-endsession.ps1') -ProjectPath $demo
& (Join-Path $kit 'automations/validate-context.ps1') -ProjectPath $demo
& (Join-Path $kit 'automations/show-context.ps1') -ProjectPath $demo
Write-Output "Abra este caminho no Claude Code: $demo"
```

O exemplo já vem com `.ai/`, um CSV fora de ordem e uma tarefa pendente. Antes do primeiro commit, espere as mensagens `Context structure valid` e `HEAD: unavailable`. A última linha mostra o caminho da cópia fictícia. Siga o [handoff do exemplo](examples/tiny-inventory/.ai/handoffs/initial-inventory.md) para exibir **Binder (7), Eraser (2), Notebook (4)** nessa ordem, preservando o CSV original. Para testar a transferência completa do Claude Code para o Codex, siga para [Experimente a transferência local](#experimente-a-transferência-local).

## 2. Instale no seu projeto

Mantenha `$kit` com o caminho absoluto da sua cópia do kit. Substitua o caminho e o nome abaixo pelos dados do seu projeto. Execute no PowerShell:

```powershell
$project = (Resolve-Path -LiteralPath (Join-Path $kit '../meu-projeto')).Path
& (Join-Path $kit 'scripts/bootstrap-ai-project.ps1') -ProjectPath $project -ProjectName 'Meu Projeto'
& (Join-Path $kit 'scripts/install-endsession.ps1') -ProjectPath $project
& (Join-Path $kit 'automations/validate-context.ps1') -ProjectPath $project
& (Join-Path $kit 'scripts/install-endsession.ps1') -ProjectPath $project -Check
```

1. **Inicialize** a estrutura compartilhada em `.ai/` e as instruções de agente que estiverem ausentes na raiz. Preencha os campos iniciais com fatos do projeto.
2. **Instale os adaptadores** se usar Codex ou Claude Code. O instalador preserva variantes existentes. `-Check` indica cópias ausentes ou divergentes sem gravar arquivos.
3. **Valide** a presença dos arquivos e diretórios obrigatórios e confirme que os arquivos têm conteúdo. Revise os registros separadamente para conferir se estão corretos.
4. **Revise as instruções existentes** em `AGENTS.md` e `CLAUDE.md`, se houver. Aponte esses arquivos para o contexto compartilhado em `.ai/INDEX.md`.

Se o projeto já tem `.ai/`, confira o conteúdo e leia o [guia de instalação e atualização](scripts/README.md). `-BackupExisting` cria uma cópia em um diretório temporário local privado e preenche arquivos ausentes. A instalação recusa destinos vinculados, mesmo com `-Force`. Revise as variantes locais antes de usar `-Force`.

## 3. Abra, registre e transfira uma tarefa

Para praticar com o exemplo, execute `$project = $demo`.

1. **Leia o estado atual.** No PowerShell, rode `& (Join-Path $kit 'automations/show-context.ps1') -ProjectPath $project`. O comando mostra o estado Git e quatro arquivos Markdown localmente. No Claude Code, você também pode enviar `/startsession` na raiz do projeto para obter um diagnóstico assistido. Envie uma mensagem separada quando quiser iniciar a tarefa. No Codex, abra a raiz do projeto e peça ao agente que leia `AGENTS.md`, `.ai/INDEX.md` e `.ai/NEXT_SESSION.md` antes de retomar.
2. **Registre o que aconteceu.** Anote o resultado, arquivos alterados, validações, decisões e pendências em uma sessão. Atualize o estado compartilhado e as tarefas quando houver mudanças. Use o modelo de handoff quando outra pessoa ou agente for continuar.
3. **Encerre a sessão.** No chat, use `$endsession` no Codex ou `/endsession` no Claude Code após instalar os adaptadores. Peça um handoff se o próximo agente precisar dos detalhes. Revise o Markdown gerado e o diff do Git.
4. **Transfira pelo Git.** Faça commit dos arquivos revisados e destinados ao compartilhamento. Faça push se a próxima cópia precisar do remoto. Em outro chat, aberto na raiz da cópia de destino, peça ao agente para ler o handoff, conferir o commit de referência e explicar o próximo passo antes de continuar.

**Reserve cota para o handoff.** Se o cliente mostrar a cota restante do modelo em uso, acione o encerramento por volta de **10% restantes** e use **8%** como limite para começar. Antecipe se houver muitos arquivos, decisões ou validações a resumir. A cota necessária depende do volume de informações a registrar. Se já estiver com pouca cota, priorize o estado atual, o que foi validado e o próximo passo seguro.

Para uma **sessão manual**, execute os comandos abaixo no PowerShell com `$project` apontando para a raiz da cópia Git. Os scripts conferem essa raiz antes de registrar a branch e o commit. Use este fluxo no lugar de pedir a um agente que crie outra sessão para a mesma tarefa:

```powershell
$session = & (Join-Path $kit 'automations/start-session.ps1') -ProjectPath $project -Agent 'manual' -Topic 'Exibição do inventário'
$session
```

Edite o Markdown retornado com objetivo, trabalho, validações e próximo passo. Depois, encerre esse mesmo registro:

```powershell
& (Join-Path $kit 'automations/end-session.ps1') -ProjectPath $project -SessionFile $session
git -C $project status --short
```

O script de início retorna o caminho de um novo registro. O de encerramento acrescenta, uma única vez, o horário e o HEAD atual do Git. No fluxo manual, você preenche os registros com o [modelo de sessão](templates/session/SESSION_TEMPLATE.md) e o [modelo de handoff](templates/handoff/HANDOFF_TEMPLATE.md). Salve o handoff em `.ai/handoffs/` e referencie-o em `.ai/INDEX.md` ou `.ai/NEXT_SESSION.md` para o próximo agente encontrar.

### Experimente a transferência local

1. Abra o caminho `$demo` mostrado na tela no Claude Code. Se usar o terminal, entre nessa pasta antes de rodar `claude`. Envie `/startsession` e depois peça: “Defina a saída esperada e como conferir que o CSV ficou intacto. Deixe `show-inventory.ps1` para o Codex implementar.”
2. Envie `/endsession` e peça um handoff em `.ai/handoffs/`, com o caminho registrado em `.ai/NEXT_SESSION.md`. Confira se ele diz o que está pronto, o que falta e como validar. É aqui que termina o trabalho no primeiro chat.
3. No PowerShell, revise os arquivos listados por `git -C $demo status --short`. Prepare os arquivos do exemplo para commit e confira o diff. O bloco também inclui `show-inventory.ps1` se ele já existir. Se o script tiver outro nome, adicione-o explicitamente depois de revisá-lo.

```powershell
git -C $demo add -- .ai .agents .claude AGENTS.md CLAUDE.md README.md items.csv
if (Test-Path -LiteralPath (Join-Path $demo 'show-inventory.ps1') -PathType Leaf) {
    git -C $demo add -- show-inventory.ps1
}
git -C $demo diff --cached
```

Quando os arquivos estiverem prontos para compartilhar, faça commit e crie um segundo clone. O Git usa a identidade de commit configurada na sua máquina.

```powershell
git -C $demo commit -m "Registrar contexto do Tiny Inventory"
$receiver = "$demo-receiver"
git clone --no-hardlinks $demo $receiver
git -C $receiver log -1 --oneline
Write-Output "Abra este caminho em um chat novo no Codex: $receiver"
```

**Troque de agente agora.** Abra o caminho `$receiver` mostrado na tela em um chat novo no Codex. Peça: “Leia as instruções do projeto, o índice de contexto e o handoff. Qual tarefa está pendente, o que já foi verificado e qual é o próximo passo?” Se a resposta bater com o handoff, peça ao Codex para executar a próxima etapa. No exemplo, verifique a saída em ordem alfabética e confirme que `git -C $receiver diff HEAD -- items.csv` não imprime diferenças. Em projetos reais, prepare para commit apenas os arquivos que pretende compartilhar, incluindo mudanças de código quando fizerem parte da transferência.

## Referência de arquivos e comandos

| Item | Para que serve |
| --- | --- |
| `.ai/INDEX.md`, `PROJECT.md`, `CURRENT_STATE.md` | Localizar o contexto, explicar o projeto e resumir o estado atual. |
| `.ai/TASKS.md`, `NEXT_SESSION.md`, `DECISIONS.md` | Acompanhar tarefas, indicar a próxima ação e registrar decisões que afetam o trabalho futuro. |
| `.ai/AGENTS.md`, `WORKFLOW.md`, `KNOWN_ISSUES.md` | Explicar como usar o contexto, orientar o ciclo de trabalho e registrar problemas conhecidos. |
| `.ai/CHANGELOG_AI.md`, `sessions/`, `handoffs/` | Registrar mudanças no contexto, evidências de uma sessão e instruções de retomada. |
| `scripts/bootstrap-ai-project.ps1` | Criar a estrutura do contexto e as instruções de raiz que estiverem ausentes. |
| `scripts/install-endsession.ps1` | Instalar os adaptadores opcionais para Codex e Claude Code. |
| `automations/show-context.ps1` | Mostrar o estado Git e o conteúdo limitado dos quatro arquivos Markdown previstos. |
| `automations/validate-context.ps1` | Validar a presença e a estrutura básica dos arquivos de contexto. |
| `automations/start-session.ps1`, `end-session.ps1` | Criar um registro único e anotar os dados de encerramento naquele mesmo registro. |
| `tests/context-smoke.ps1` | Testar o kit em repositórios Git descartáveis sem acionar clientes de IA. |

## Permissões, compartilhamento e compatibilidade

Os comandos de sessão são acionados explicitamente. Commit e push são ações separadas. Revise `.ai/` antes de compartilhar e mantenha tokens, credenciais, dados privados e transcrições integrais fora dos registros. Nos chats, o acesso a arquivos e ferramentas depende das permissões do cliente. Para inspecionar sem chamar um modelo, use `show-context.ps1`.

### Validação

- **Scripts:** A matriz de CI cobre Windows PowerShell 5.1, PowerShell 7 no Windows e PowerShell 7 no Ubuntu. Também rodamos a suíte localmente no Ubuntu pelo WSL 2.
- **Handoff entre clientes:** Em um piloto real no Windows, o Claude Code 2.1.132 transferiu a tarefa fictícia pelo Git para um agente Codex novo. O agente concluiu a tarefa e preservou o CSV original.

Para rodar os testes dos scripts a partir da cópia do kit:

```powershell
& (Join-Path $kit 'tests/context-smoke.ps1')
```

Veja o [protocolo de sessão](automations/ENDSESSION.md), os [critérios de lançamento](docs/release-checklist.md) e o [guia de contribuição](CONTRIBUTING.md).

## Origem e licença

Criado por **Igor Fernando Camargos Silva**, a partir de um fluxo desenvolvido na Painner. [GitHub](https://github.com/igufernando) · [LinkedIn](https://www.linkedin.com/in/igorfernandocs/)

Licença [BSD Zero Clause](LICENSE).
