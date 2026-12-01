# First preview

- [x] Confirm the name Agent Handoff Kit and credit Igor Fernando Camargos Silva.
- [x] Run the smoke tests in CI on Windows PowerShell 5.1 and PowerShell 7 on Windows and Ubuntu.
- [x] Run a handoff on the fictional project from Claude Code to a fresh Codex agent. Verify the receiving agent can recover the pending task and evidence from the committed files alone.
- [x] Review the export and its new Git history for internal material and secrets before private staging.
- [x] Create the private staging remote in the intended organization and review repository settings.
- [ ] Confirm the exact preview commit, its CI result, and the release notes.
- [x] Get approval to make the repository public.
- [ ] Recheck repository protections after the visibility change.
- [ ] Tag `v0.1.0` and publish as a preview with the verified client and platform matrix.

## Validation notes

- Script test scope: Windows PowerShell 5.1, PowerShell 7 on Windows and Ubuntu Linux, and local PowerShell 7 on Ubuntu via WSL 2. The client integration scope is Claude Code and Codex.
- The Windows pilot exercised Claude Code 2.1.132, a fresh Codex receiver, Windows PowerShell 5.1 and PowerShell 7. The receiver recovered the handoff in a separate clone and preserved the CSV byte for byte.
- Claude Code's assisted diagnostic preserved the working tree in the tested cases. It also read a synthetic canary from a CSV in one run despite Markdown instructions to stay within context files. Treat the command as model guidance and apply the client's permission controls for any required file boundary.
- The local diagnostic is the option for inspecting the four named context files without involving a model. The smoke suite checks HEAD, untracked files, missing context, preservation of the checkout and exclusion of an unrelated CSV's contents.
- Staging review checked the file list at every reachable commit and ran Gitleaks against the tracked history and working tree. Run the review again for the final public release, including CI logs.
