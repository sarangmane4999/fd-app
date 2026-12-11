---
description: Always-on project rule requiring verified completion checks and safe GitHub auto-sync after completing any code or configuration changes in this workspace.
---

# Project Rules & Permanent GitHub Auto-Sync Workflow

Whenever you make any changes to this repository in Antigravity and the requested task is **100% completed**, you **MUST** automatically sync the relevant changes to the connected GitHub repository (`origin`, `https://github.com/sarangmane4999/fd-app.git`) before finishing your final response.

Follow the full procedure in [`.agents/skills/github-auto-sync/SKILL.md`](.agents/skills/github-auto-sync/SKILL.md):

1. **Confirm 100% Completion First**:
   - Never run commit/push on partial work, failing tests/builds, unresolved errors, or when pausing to ask the user a clarifying question.
2. **Run Required Verification Checks**:
   - Confirm [`index.html`](index.html), [`android/app/src/main/assets/index.html`](android/app/src/main/assets/index.html), and [`web_ios_deploy/index.html`](web_ios_deploy/index.html) are identical whenever [`index.html`](index.html) is modified (and [`manifest.json`](manifest.json) matches [`web_ios_deploy/manifest.json`](web_ios_deploy/manifest.json)).
   - Validate JavaScript syntax and DOM element IDs in [`index.html`](index.html) using Node.js.
   - If Android Java/XML/Gradle files or assets changed and local Android SDK/JDK tools are available, run `assembleDebug` to verify compilation succeeds cleanly.
3. **Safety, Privacy & Conflict Guards**:
   - Never stage or push secrets, tokens, keys (`.env`, `.jks`, `.keystore`, `.pem`, `.key`), build binaries (`.apk`, `.zip`, `.aab`, `.ipa`), or temporary debug files.
   - Never force-push (`--force` / `-f`) or overwrite remote commits. Run non-force fetch/status checks first; if remote has diverged or an error/conflict occurs, **stop immediately and notify the user**.
4. **Commit & Push Automatically**:
   - Run `.agents/skills/github-auto-sync/scripts/sync-github.ps1 -CommitMessage "<meaningful conventional commit message>"` (using concise Conventional Commits like `feat: ...`, `fix: ...`, `chore: ...`) and report the commit hash and push status in your final response.
