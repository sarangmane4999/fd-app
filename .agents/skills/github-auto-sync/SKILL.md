---
name: github-auto-sync
description: >-
  Permanent workflow to validate changes, guard against secrets and merge conflicts,
  and automatically commit and push completed work to the connected GitHub repository.
  Activate whenever finishing any file changes in this workspace.
---

# GitHub Auto-Sync Workflow (`fd-app`)

Use this workflow at the end of every task that modifies files in this repository, **only after** all requested changes and checks are 100% complete.

## Hard Safety Rules

1. **Never push incomplete work**: Only run after all edits, asset syncs, and tests pass.
2. **Never expose sensitive files**: Reject staging `.env*`, keystores (`*.jks`, `*.keystore`), private keys (`*.pem`, `*.key`, `*.p12`), credential JSONs, API keys, or build binaries (`*.apk`, `*.zip`, `*.aab`, `*.ipa`).
3. **Never overwrite GitHub history**: Never use `--force`, `-f`, or `--force-with-lease`. Fetch `origin` before pushing; if the remote branch is ahead or diverged, stop and notify the user.
4. **Never commit unverified asset drift**: Whenever `index.html` or `manifest.json` changes, `android/app/src/main/assets/index.html`, `web_ios_deploy/index.html`, and `web_ios_deploy/manifest.json` must match before committing.

## Execution Steps

1. Run the automated preflight, verification, commit, and push script:

   ```powershell
   powershell -ExecutionPolicy Bypass -File ".agents/skills/github-auto-sync/scripts/sync-github.ps1" -CommitMessage "<type>: <meaningful summary>"
   ```

   Pass `-DryRun` if you want to test all checks and diff guards without committing or pushing.

2. Verify the script exits with code `0` and prints `[OK] Pushed commit ... to origin/<branch>`.
3. If the script fails (critical check error, detected secret, remote divergence/conflict, or authentication/network failure):
   - **Do NOT force-push or bypass the check.**
   - Inspect the error output and notify the user clearly with what failed and what action is needed.
