# Lab 3 — the two caches, measured

Both runs are `pipeline-lab-03` on branch `lab-03`, same Dockerfile and same requirements.
The cold run started after I deleted every entry in Actions → Caches.

| Run | URL | Whole run | `build-and-test / build` | build-push step |
|---|---|---|---|---|
| cold, caches deleted | https://github.com/vloziak/catshop-labs/actions/runs/46987802587 | 181 s | 114 s | 87 s |
| warm | https://github.com/vloziak/catshop-labs/actions/runs/46988893862 | 94 s | 27 s | 7 s |

**Saved:** 87 s on the whole run (181 s → 94 s, 48% faster). Almost all of it is the layer
cache: the build-push step went from 87 s to 7 s, because every layer, including the
`pip install` in the builder stage, came back from the cache instead of being rebuilt.
The pip cache saves only a second or two on the `test` job: the four packages are small and
downloading them is already fast.

## What each cache does

- **Dependency cache** — `actions/cache` on `~/.cache/pip`, in the `test` job of
  `_build-and-test.yml`, right before the composite action installs the requirements. Key: `pip-<os>-py<version>-<hashFiles(requirements*.txt)>`,
  with `restore-keys: pip-<os>-py<version>-` as the prefix fallback.
- **Layer cache** — `cache-from` / `cache-to` with `type=gha,mode=max` in `_build-and-test.yml`.
  `mode=max` also keeps the layers of the `builder` stage, where `pip install` runs.
