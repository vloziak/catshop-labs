# Lab 3 — the two caches, measured

Both runs are `pipeline-lab-03` on branch `lab-03`, same Dockerfile and same requirements.
The cold run started after I deleted every entry in Actions → Caches.

| Run | URL | Whole run | `build-and-test / build` | build-push step |
|---|---|---|---|---|
| cold, caches deleted | https://github.com/vloziak/catshop-labs/actions/runs/46987802587 | 181 s | 114 s | 87 s |
| warm | _TODO_ | _TODO_ | _TODO_ | _TODO_ |

**Saved:** _TODO_

## What each cache does

- **Dependency cache** — `actions/cache` on `~/.cache/pip`, inside the composite action
  `.github/actions/python-deps`. Key: `pip-<os>-py<version>-<hashFiles(requirements*.txt)>`,
  with `restore-keys: pip-<os>-py<version>-` as the prefix fallback.
- **Layer cache** — `cache-from` / `cache-to` with `type=gha,mode=max` in `_build-and-test.yml`.
  `mode=max` also keeps the layers of the `builder` stage, where `pip install` runs.
