# Keepsake release dispatch (repo-specific reference)

Only for the Keepsake app. Repos:

- source: `2806577488/keepsake`
- build/release: `2806577488/keepsake-build` (workflow `release.yml`)
- App update channel reads Releases from `keepsake-build`, **not** the source repo.

Version rules:

- `pubspec.yaml` `version:` must equal the source tag (`v<version>`).
- The source repo must contain **no** `.github/workflows/`; CI lives only in `keepsake-build`.
- Annotated tag body becomes the release changelog (build pipeline reads it).

Dispatch:

```powershell
$headers = @{ Authorization = "Bearer $env:GH_TOKEN"; 'User-Agent' = 'dsh'; Accept = 'application/vnd.github+json' }
$body = '{"ref":"main","inputs":{"source_ref":"v<version>","version":"<version>","force":"false"}}'
Invoke-WebRequest -Method Post -ContentType 'application/json' -Body $body `
  -Uri 'https://api.github.com/repos/2806577488/keepsake-build/actions/workflows/release.yml/dispatches' `
  -Headers $headers -UseBasicParsing
```

The build workflow is `keepsake-release`-concurrency serialized; a second tag queues behind the
first. Release assets: split-ABI APKs, `.sha256`, `cert-*.txt`, `patches.json`, delta patches.
