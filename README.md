# Delegate to Antigravity

Codex skill for delegating bounded sidecar engineering tasks to Google Antigravity CLI (`agy`) or Gemini CLI, while Codex keeps ownership of final integration and user-facing decisions.

## What This Skill Does

- Routes bounded subtasks to Antigravity CLI first, then Gemini CLI when explicitly selected.
- Supports sidecar work such as codebase exploration, review, test planning, UI verification, docs lookup, and isolated implementation-worker tasks.
- Keeps delegation prompts scoped with explicit allowed files, output format, and safety boundaries.
- Automatically adds the current workspace to Antigravity CLI `trustedWorkspaces` when `agy` needs workspace trust, retries once, then asks for interactive login/session completion only if still required.
- Stores invocation output under `delegate-to-antigravity/artifacts/` at runtime. Artifacts are ignored by git.

## Requirements

- Windows PowerShell.
- Codex with local skills enabled.
- Google Antigravity CLI installed as `agy`.
- Gemini CLI installed as `gemini` for explicit Gemini fallback.

Install commands used during development:

```powershell
irm https://antigravity.google/cli/install.ps1 | iex
npm install -g @google/gemini-cli@latest
```

Authenticate once:

```powershell
agy
gemini
```

## Install Into Codex

Clone this repository:

```powershell
git clone https://github.com/baadir/Delegate_antigravity.git
```

Copy the skill folder into Codex skills:

```powershell
$source = ".\Delegate_antigravity\delegate-to-antigravity"
$target = "$env:USERPROFILE\.codex\skills\delegate-to-antigravity"
New-Item -ItemType Directory -Path "$env:USERPROFILE\.codex\skills" -Force | Out-Null
Copy-Item -LiteralPath $source -Destination $target -Recurse -Force
```

Validate:

```powershell
python "$env:USERPROFILE\.codex\skills\.system\skill-creator\scripts\quick_validate.py" "$env:USERPROFILE\.codex\skills\delegate-to-antigravity"
```

## Usage

In any Codex project, invoke:

```text
Use $delegate-to-antigravity to delegate this review task to Antigravity CLI.
```

Turkish example:

```text
$delegate-to-antigravity kullanarak bu isi Antigravity CLI / Gemini sub agent'lara bol.
```

The wrapper can also be run directly:

```powershell
$prompt = ".\tmp\prompt.md"
.\delegate-to-antigravity\scripts\invoke-google-agent.ps1 `
  -TaskType reviewer `
  -PromptFile $prompt `
  -Workspace "D:\path\to\project" `
  -PreferredTool auto
```

## Runtime Behavior

`-PreferredTool auto` checks tools in this order:

1. `agy`
2. `antigravity`
3. `gemini`

If Antigravity exists but returns no non-interactive output, the wrapper:

1. Adds the workspace path to `%USERPROFILE%\.gemini\antigravity-cli\settings.json` under `trustedWorkspaces`.
2. Retries the same prompt once.
3. If still empty, writes `auth_required` artifacts and opens a visible PowerShell window running `agy` in the workspace.

Codex should then wait for the user to complete any remaining login/session step and rerun the delegation.

## Safety Notes

- Do not delegate secrets, `.env` files, private keys, tokens, production deploys, live migrations, or destructive git operations.
- Default delegated work should be read-only unless the user explicitly asks for a worker to edit a bounded write set.
- Treat Google-agent output as advisory and verify before applying findings.
