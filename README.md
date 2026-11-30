# Agent Handoff Kit

[Português](README.pt-BR.md)

Pick up a coding task in a new AI chat using handoff notes committed alongside the code. This kit gives teams a shared Markdown layout, session helpers, and instructions for Codex and Claude Code.

## Quick start

From the kit directory, with Git and PowerShell available, point the installer at an existing local Git project:

```powershell
$project = Resolve-Path '../my-project'
./scripts/bootstrap-ai-project.ps1 -ProjectPath $project -ProjectName 'My Project'
./scripts/install-endsession.ps1 -ProjectPath $project
./automations/validate-context.ps1 -ProjectPath $project
```

Review the generated files and replace placeholders with project facts. For a project that already has `.ai/`, see the [installation and upgrade guide](scripts/README.md) before running the bootstrap. Review any existing root `AGENTS.md` or `CLAUDE.md` and link them to the shared context.

## First handoff

1. Review the pending work locally with `./automations/show-context.ps1 -ProjectPath $project`. It prints Git status and four named context files without starting a model. For an assisted summary in Claude Code, use `/startsession`. In Codex, ask the agent to read the project instructions and resume from `.ai/NEXT_SESSION.md`.
2. When pausing a task, use `$endsession` in Codex or `/endsession` in Claude Code. Ask for a handoff when another agent will take over. Review the generated notes.
3. Commit the context if you want it available in another checkout. Open a fresh chat, ask the next agent to read the handoff and check its reference commit and suggested next action.

The commands are invoked explicitly. Starting a chat or closing a window does not update the notes. Commit and push are separate actions that require an explicit request. Other agents can follow the same Markdown workflow manually when they have access to the project files.

`/startsession` asks Claude Code to diagnose and stop. Its Markdown instructions guide behavior. Your client's permissions control file access. Use the local helper when you want an inspection without handing repository content to a model.

See the [fictional example](examples/tiny-inventory/README.md) and [the session protocol](automations/ENDSESSION.md). Run `./tests/context-smoke.ps1` to test installation, concurrent session creation and repeatable close on a temporary Git project.

## Verified compatibility

- **Script suite:** Windows PowerShell 5.1, PowerShell 7 on Windows, and PowerShell 7 on Ubuntu. The Ubuntu job also checks that the local diagnostic skips symbolic links.
- **Handoff pilot:** Claude Code 2.1.132 → a fresh Codex agent using a separate clone of the fictional repository. The receiving agent recovered the pending task from Git, completed it and preserved the source CSV.

The smoke suite verifies scripts and templates. The live pilot verifies the handoff in the clients used for that test. See the [release checks](docs/release-checklist.md) for details.

## Origin and license

Created by **Igor Fernando Camargos Silva**, based on a workflow developed at Painner. [GitHub](https://github.com/igufernando) · [LinkedIn](https://www.linkedin.com/in/igorfernandocs/)

Released under the [BSD Zero Clause License](LICENSE).
