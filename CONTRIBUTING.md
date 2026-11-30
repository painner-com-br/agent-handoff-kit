# Contributing

Describe the behavior that needs to change and how to reproduce it in a fictional repository. Keep examples free of customer data, credentials, private paths and chat transcripts.

Edit the canonical instructions in `.agents/skills/endsession/SKILL.md`. The Claude Code closing command references that file. Change the scripts and tests together when the behavior changes.

Run `./tests/context-smoke.ps1` before opening a pull request. Document the PowerShell version and operating system you used. If you tested an actual agent handoff, include the clients and the steps that worked.
