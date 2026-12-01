# Agent Handoff Kit

[Leia em português](README.pt-BR.md)

Pick up a task in a new AI coding session using Markdown files versioned alongside the code. One person or agent records what changed, what was verified, and what comes next. The next session reads those records from the Git checkout.

## What problem does it solve?

Imagine you agree on an inventory report in one chat and open a new chat to implement it. The next agent can see the CSV, but the decisions are still in the first chat: display the rows alphabetically, keep the source CSV unchanged and check the exact output. You have to explain the task again, and a missing detail can lead the new agent to reorder the source file.

In the [Tiny Inventory pilot](examples/tiny-inventory/README.md), Claude Code saved those decisions and the pending task in a handoff under `.ai/`. The handoff went into a Git commit. In a separate clone, a fresh Codex agent read the record, implemented the display and verified that the source CSV stayed byte-for-byte identical.

The timeline below illustrates a morning session. Times are examples, and the chat commands are entered by the person running the session.

```mermaid
sequenceDiagram
    participant M as Maintainer
    participant A as Claude Code
    participant R as .ai/ and Git
    participant B as Codex

    M->>A: 09:00 · Open with /startsession
    A-->>M: Report Git status and the pending task
    M->>A: 09:05 · Define the inventory report
    A-->>M: Display alphabetically and preserve the CSV
    M->>A: 09:20 · Close with /endsession
    A->>R: Save session, handoff and next action in .ai/
    M->>R: 09:22 · Review the notes and run git commit
    M->>B: 09:30 · Resume in the second clone
    B->>R: Read the committed handoff
    B-->>M: 09:45 · Verify output and unchanged CSV hash
```

In the new chat, ask the agent to confirm **what is pending, what was verified, and what comes next**. If you pause again in Codex, use `$endsession` to record the new result.

## Requirements

**Validated scope:** Claude Code and Codex. The scripts were tested on Windows and Ubuntu Linux, including Ubuntu on WSL 2. The live handoff between the two clients ran on Windows.

- Git 2.28 or newer for the walkthrough commands.
- Windows PowerShell 5.1 or PowerShell 7 on Windows. On Linux and WSL 2, use PowerShell 7 (`pwsh`).
- An existing local Git project for installation. To learn the workflow first, use the fictional example below.
- Codex or Claude Code if you want the optional agent commands. The PowerShell helpers work independently.

### Open the right shell

**Windows:** Open Windows PowerShell 5.1 or PowerShell 7 and start at step 1.

**Linux or WSL 2:** Install Git with your distribution's package manager and [PowerShell 7 for that distribution](https://learn.microsoft.com/en-us/powershell/scripting/install/linux-overview). On Ubuntu or Debian, install Git with `sudo apt update` followed by `sudo apt install git` if needed.

On Windows with WSL, follow the [WSL installation guide](https://learn.microsoft.com/en-us/windows/wsl/install) if needed. Run `wsl --list --verbose` in a Windows terminal to see your distributions, then enter Ubuntu with `wsl -d Ubuntu` (substitute the name shown in the list). Use the tools installed **inside that distribution**. Keep the Git checkouts in the Linux filesystem, for example under `~/projects`. [WSL filesystem guidance](https://learn.microsoft.com/en-us/windows/wsl/filesystems)

From your Linux or WSL shell (Bash):

```bash
git --version
pwsh --version
mkdir -p "$HOME/projects"
cd "$HOME/projects"
pwsh
```

Once PowerShell opens, run step 1 below. For terminal sessions with the agents, follow the [Claude Code installation guide](https://code.claude.com/docs/en/overview#get-started) and the [Codex CLI guide](https://developers.openai.com/codex/cli) for your environment. In WSL, launch the clients from the Linux checkout using the Linux commands `claude` and `codex`.

## 1. Try the fictional example

Run this block in PowerShell from the directory where you want to keep the kit:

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
Write-Output "Open this path in Claude Code: $demo"
```

The example comes with `.ai/`, an unsorted CSV and a pending task. Expect `Context structure valid` and `HEAD: unavailable` before the first commit. The last line shows the demo path. Follow [the example handoff](examples/tiny-inventory/.ai/handoffs/initial-inventory.md) to display **Binder (7), Eraser (2), Notebook (4)** in that order while preserving the source CSV. To try the full Claude Code → Codex transfer, continue at [Try the transfer locally](#try-the-transfer-locally).

## 2. Install in your own project

Keep `$kit` set to the absolute path of your kit clone. Replace the path and display name below with your project details. Run the block in PowerShell:

```powershell
$project = (Resolve-Path -LiteralPath (Join-Path $kit '../my-project')).Path
& (Join-Path $kit 'scripts/bootstrap-ai-project.ps1') -ProjectPath $project -ProjectName 'My Project'
& (Join-Path $kit 'scripts/install-endsession.ps1') -ProjectPath $project
& (Join-Path $kit 'automations/validate-context.ps1') -ProjectPath $project
& (Join-Path $kit 'scripts/install-endsession.ps1') -ProjectPath $project -Check
```

1. **Bootstrap** creates the shared files in `.ai/` and adds root instructions for agents where they are missing. Fill the placeholders with facts about your project.
2. **Install the adapters** if you use Codex or Claude Code. Existing variants are preserved. `-Check` reports missing or different copies without writing.
3. **Validate** to confirm that required files and directories are present and the files are non-empty. Review the records separately for accuracy.
4. **Review existing root instructions** in `AGENTS.md` and `CLAUDE.md`, if present. Point them to your shared context in `.ai/INDEX.md`.

For a project that already has `.ai/`, review its contents and use the [installation and upgrade guide](scripts/README.md). `-BackupExisting` creates a backup in a private local temporary directory and fills missing files. Installation refuses linked destination paths, including with `-Force`. Review the local variants before invoking `-Force`.

## 3. Open, record and transfer a task

These steps work in the demo. Set `$project = $demo` to use it.

1. **Read the current state.** In PowerShell, run `& (Join-Path $kit 'automations/show-context.ps1') -ProjectPath $project`. It prints Git status and four named Markdown files locally. In Claude Code, you can also send `/startsession` from the project root for an assisted diagnosis, then send a separate message asking for the task. In Codex, open the project root and ask the agent to read `AGENTS.md`, `.ai/INDEX.md` and `.ai/NEXT_SESSION.md` before resuming.
2. **Record what happened.** Capture the result, changed files, validation results, decisions and open work in a session note. Update the shared state and tasks when they change. Use the handoff template when someone else will take over.
3. **Close the session.** From the agent chat, use `$endsession` in Codex or `/endsession` in Claude Code after installing the adapters. Ask for a handoff if the next agent needs additional detail. Review the Markdown output and the Git diff.
4. **Transfer through Git.** Commit the reviewed code and context you intend to share. Push only if the next checkout needs the remote. In another chat rooted in the receiving checkout, ask the agent to read the handoff, confirm the reference commit and explain the next action before proceeding.

**Save quota for the handoff.** If your client shows the active model's remaining usage quota, aim to run the closing command at about **10% remaining** and treat **8%** as the latest point to start. Start earlier if the session touched many files or has several decisions and checks to summarize. The quota needed depends on how much you have to record. If you're already low, prioritize the current state, verified results and the next safe action.

For a **manual session**, run these commands in PowerShell with `$project` set to the Git checkout root. The helpers verify that root before recording the branch and commit. Use this in place of asking an agent to create a separate session note for the same task:

```powershell
$session = & (Join-Path $kit 'automations/start-session.ps1') -ProjectPath $project -Agent 'manual' -Topic 'Inventory display'
$session
```

Edit the returned Markdown file with the objective, work, validation and next action. Then close that same record:

```powershell
& (Join-Path $kit 'automations/end-session.ps1') -ProjectPath $project -SessionFile $session
git -C $project status --short
```

The start helper returns the path of a new session record. The end helper appends the closing time and current Git HEAD once. In the manual workflow, you fill the records: [session template](templates/session/SESSION_TEMPLATE.md) and [handoff template](templates/handoff/HANDOFF_TEMPLATE.md). Store the handoff under `.ai/handoffs/` and refer to it from `.ai/INDEX.md` or `.ai/NEXT_SESSION.md` so the next agent can find it.

### Try the transfer locally

1. Open the printed `$demo` path in Claude Code. In the CLI, set the working directory to that path before running `claude`. Send `/startsession`, then ask: “Define the expected output and how to verify that the CSV stays unchanged. Leave `show-inventory.ps1` for Codex to implement.”
2. Send `/endsession` and ask for a handoff under `.ai/handoffs/` with its path in `.ai/NEXT_SESSION.md`. Check that the handoff says what is ready, what remains and how to validate it. This is the point to stop working in the first chat.
3. In PowerShell, review the files in `git -C $demo status --short`. Stage the demo files and inspect the staged diff. The command also includes `show-inventory.ps1` if it already exists. For a script with a different name, stage it explicitly after review.

```powershell
git -C $demo add -- .ai .agents .claude AGENTS.md CLAUDE.md README.md items.csv
if (Test-Path -LiteralPath (Join-Path $demo 'show-inventory.ps1') -PathType Leaf) {
    git -C $demo add -- show-inventory.ps1
}
git -C $demo diff --cached
```

Once the staged files are ready to share, commit and clone the demo into a second directory. Git uses your configured commit identity.

```powershell
git -C $demo commit -m "Record Tiny Inventory context"
$receiver = "$demo-receiver"
git clone --no-hardlinks $demo $receiver
git -C $receiver log -1 --oneline
Write-Output "Open this path in a fresh Codex chat: $receiver"
```

**Switch agents now.** Open the printed `$receiver` path in a fresh Codex chat. Ask: “Read the project instructions, the context index and the handoff. Which task is pending, what was verified, and what should happen next?” Once the answer matches the handoff, ask Codex to carry out the next step. For this demo, verify the alphabetical output and check that `git -C $receiver diff HEAD -- items.csv` prints nothing. In a real project, stage only the files you intend to share, including code changes when they are part of the handoff.

## File and command reference

| Item | What it does |
| --- | --- |
| `.ai/INDEX.md`, `PROJECT.md`, `CURRENT_STATE.md` | Point to the context, explain the project and summarize its current state. |
| `.ai/TASKS.md`, `NEXT_SESSION.md`, `DECISIONS.md` | Track work, state the next action and record decisions that affect later work. |
| `.ai/AGENTS.md`, `WORKFLOW.md`, `KNOWN_ISSUES.md` | Explain how to use the context, guide the work cycle and record known problems. |
| `.ai/CHANGELOG_AI.md`, `sessions/`, `handoffs/` | Record context updates, evidence from a work session and instructions for the next agent. |
| `scripts/bootstrap-ai-project.ps1` | Create the project context structure and missing root instructions. |
| `scripts/install-endsession.ps1` | Install the optional Codex and Claude Code adapters. |
| `automations/show-context.ps1` | Show local Git status and the bounded contents of the four named Markdown files. |
| `automations/validate-context.ps1` | Check the presence and basic shape of project context files. |
| `automations/start-session.ps1`, `end-session.ps1` | Create a unique session note and append closing metadata to that same note. |
| `tests/context-smoke.ps1` | Exercise the kit in disposable Git repositories without starting an AI client. |

## Permissions, sharing and compatibility

Session commands are explicit. Commit and push are separate actions. Review `.ai/` before sharing it, and keep tokens, credentials, private data and full chat transcripts out of the notes. Commands in an AI chat are governed by that client's file and tool permissions. For inspection without a model, use `show-context.ps1`.

### Verification

- **Scripts:** The CI matrix covers Windows PowerShell 5.1, PowerShell 7 on Windows and PowerShell 7 on Ubuntu. We also ran the script suite locally on Ubuntu via WSL 2.
- **Client handoff:** In a live Windows pilot, Claude Code 2.1.132 handed off the fictional task through Git to a fresh Codex agent. The receiving agent completed the task and preserved the source CSV.

To run the script tests from the kit clone:

```powershell
& (Join-Path $kit 'tests/context-smoke.ps1')
```

See the [session protocol](automations/ENDSESSION.md), [release checks](docs/release-checklist.md) and [contribution guide](CONTRIBUTING.md).

## Origin and license

Created by **Igor Fernando Camargos Silva**, based on a workflow developed at Painner. [GitHub](https://github.com/igufernando) · [LinkedIn](https://www.linkedin.com/in/igorfernandocs/)

Released under the [BSD Zero Clause License](LICENSE).
