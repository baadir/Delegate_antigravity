# Codex Agent Instructions

Use this file when another Codex agent is asked to install, update, or use this repository.

## Install Or Update The Skill

1. Locate the repository root.
2. Copy the `delegate-to-antigravity` directory to:

   ```text
   %USERPROFILE%\.codex\skills\delegate-to-antigravity
   ```

3. Do not copy runtime `artifacts/` into the installed skill if present.
4. Validate the installed skill with:

   ```powershell
   python "$env:USERPROFILE\.codex\skills\.system\skill-creator\scripts\quick_validate.py" "$env:USERPROFILE\.codex\skills\delegate-to-antigravity"
   ```

## When To Use The Skill

Use `$delegate-to-antigravity` when the user asks to delegate bounded work to Google Antigravity CLI, Gemini CLI, Google Gemini models, Antigravity models, subagents, parallel agents, or independent Google-agent review.

Good delegated tasks:

- codebase exploration;
- independent bug/risk review;
- test scenario generation;
- docs lookup;
- browser/UI verification;
- isolated implementation-worker edits with an explicit write set.

Do not delegate:

- secrets, tokens, credentials, `.env` files, or private keys;
- production deploys or live migrations;
- destructive git operations;
- broad tasks without a bounded scope.

## Operational Rules

- Keep Codex responsible for the critical path, final code integration, and final answer.
- Use `-PreferredTool auto` unless the user explicitly asks for Gemini.
- If the wrapper returns `auth_required`, read the artifact summary, tell the user what interactive step remains, and wait for the user to return.
- If Antigravity output is empty, trust automation may already have updated `%USERPROFILE%\.gemini\antigravity-cli\settings.json`.
- Verify delegated findings locally before applying them or presenting them as fact.

## Direct Wrapper Example

```powershell
$skill = "$env:USERPROFILE\.codex\skills\delegate-to-antigravity"
$prompt = Join-Path $env:TEMP "delegation-prompt.md"
@'
Task type: reviewer
Workspace: D:\path\to\repo
Scope: changed files only

Review for bugs and missing tests. Do not modify files.

Return findings first, ordered by severity.
'@ | Set-Content -LiteralPath $prompt -Encoding UTF8

& "$skill\scripts\invoke-google-agent.ps1" `
  -TaskType reviewer `
  -PromptFile $prompt `
  -Workspace "D:\path\to\repo" `
  -PreferredTool auto
```

## Maintenance Notes

- Keep `SKILL.md` concise; put detailed templates and routing guidance in `references/`.
- Keep scripts deterministic and defensive.
- Run the skill validator after any change.
- Do not commit runtime `artifacts/`, temp prompt files, or machine-local auth files.
