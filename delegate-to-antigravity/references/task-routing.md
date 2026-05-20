# Task Routing

Use delegation for bounded sidecar work. Codex remains the owner of final decisions, code integration, and user communication.

## Default Tool Selection

- Prefer `agy` when the Antigravity CLI is installed under that command.
- Fall back to `antigravity` when that is the installed command.
- Fall back to `gemini` when Antigravity CLI is unavailable.
- Do not fall back to `gemini` when Antigravity CLI exists but needs interactive login or session setup. First trust the workspace through Antigravity CLI settings, retry once, then start Antigravity in the target workspace and hand control to the user only if interaction is still required.
- If no command exists on PATH, report the setup failure and keep working locally.

The wrapper uses this order automatically with `-PreferredTool auto`.

## Antigravity Auth And Trust Handoff

If `agy --print` returns exit code 0 with no output, first add the workspace to `%USERPROFILE%\.gemini\antigravity-cli\settings.json` under `trustedWorkspaces` and retry the same prompt once.

If the retry still returns no output, or the artifact indicates `auth_required`, assume Antigravity needs interactive login or session initialization.

Codex should:

- stop the current delegation attempt;
- tell the user a visible PowerShell window has been opened in the workspace running `agy`;
- state that the wrapper already attempted to trust the workspace in settings;
- ask the user to finish any remaining Antigravity login or session setup there;
- wait until the user returns and says auth is complete;
- rerun the original delegation after the user hands control back.

Manual fallback command for the user:

```powershell
cd <workspace>
agy
```

## Task Types

| Task type | Delegate when | Default mode | Expected output |
| --- | --- | --- | --- |
| `explorer` | Codebase mapping, dependency tracing, architecture questions | Read-only | Findings with file references and confidence |
| `reviewer` | Independent bug/risk review of a patch or area | Read-only | Ordered findings, severity, file/line evidence |
| `test-writer` | Test-case design or draft test implementation | Read-only by default | Test scenarios or patch proposal |
| `ui-verifier` | Browser/UI flow verification or screenshot-driven checks | Read-only unless explicitly allowed | Steps attempted, evidence, failures |
| `docs-lookup` | Current docs or API behavior lookup | Read-only | Source links and concise guidance |
| `implementation-worker` | Isolated code edits in a disjoint file set | Mutating only when explicit | Changed files, tests run, risks |

## Model and Surface Guidance

- Use Antigravity CLI for agentic workflows that benefit from editor, terminal, and browser coordination.
- Use Gemini CLI for codebase investigation, subagent-style research, docs lookup, and quick independent reviews.
- Use the most capable available model for architecture, security-sensitive review, or subtle debugging.
- Use a faster model for low-risk summarization, test-case brainstorming, or repetitive docs lookup.
- Do not hard-code model names in prompts unless the user asks; Google CLI model names and availability can change.

## Safety Boundaries

Never delegate:

- secrets, credentials, tokens, `.env` contents, private keys, or account recovery flows;
- production deploys, live database migrations, billing/account changes, or irreversible operations;
- destructive git operations such as reset, clean, force-push, or branch deletion;
- broad tasks without an explicit scope, such as "fix the repo";
- tasks requiring private data that is not necessary for the subtask.

Require explicit user intent before allowing delegated file edits. If edits are allowed, constrain the write set and state that the agent must not revert unrelated changes.

## Integration Rules

- Read the raw artifact before trusting the summary.
- Verify any claimed file path, failing test, or API behavior locally when practical.
- If delegated output conflicts with local evidence, prefer local evidence and note the disagreement.
- Apply findings selectively; do not paste large delegated outputs into final responses.
