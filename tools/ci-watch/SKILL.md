---
name: ci-watch
description: Use for GitHub Actions runs in any repository. Dispatch a workflow, then watch the run with a background job instead of sleeping or polling in-turn; read artifacts or failure logs only when the watcher reports completion or failure.
---

# GitHub Actions watcher

Rules:

1. Never `Start-Sleep` on a build inside the turn. Dispatch, then start a **background job** with
   this skill's `scripts/ci_watch.ps1`; continue with unrelated work or end the turn.
2. Only when the watcher reports `BUILD_OK` do you fetch artifacts. Only on `BUILD_FAIL` do you pull
   the failing job logs.
3. Repository-specific dispatch details (workflow file, inputs, version/tag rules) belong in
   `references/<repo>.md`, loaded only for that repo. Do not bake one repo's rules into this file.

Dispatch shape (replace placeholders; check the repo's workflow file for real inputs):

```powershell
$headers = @{ Authorization = "Bearer $env:GH_TOKEN"; 'User-Agent' = 'dsh'; Accept = 'application/vnd.github+json' }
$body = '{"ref":"main","inputs":{}}'
Invoke-WebRequest -Method Post -ContentType 'application/json' -Body $body `
  -Uri 'https://api.github.com/repos/<owner>/<repo>/actions/workflows/<workflow>.yml/dispatches' `
  -Headers $headers -UseBasicParsing

$runs = Invoke-RestMethod -Uri 'https://api.github.com/repos/<owner>/<repo>/actions/runs?per_page=1' -Headers $headers
$runs.workflow_runs[0].id
```

Watch (background job, not in-turn). Run it with PowerShell, **not cmd** — under cmd the `&`
operator and `.ps1` path fail with “文件名、目录名或卷标语法不正确”:

```powershell
& '<this-skill-dir>\scripts\ci_watch.ps1' -Repo '<owner>/<repo>' -RunId <id> -Token $env:GH_TOKEN
```

The watcher prints one status line per state change, then `RUN_URL=...` and `BUILD_OK` / `BUILD_FAIL`
(plus `FAILED_JOB ...`). It polls every 20 s.

On completion, finish the task from the notification; do not re-poll the API in-turn unless the
watcher is missing.
