# Concurrency — one run per branch

The block in `.github/workflows/pipeline-lab-03.yml`:

```yaml
concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: ${{ github.ref != 'refs/heads/main' }}
```

- **group** — the workflow name plus the ref, so `lab-03` only waits for `lab-03`, and another
  workflow (the grader) never queues behind this one.
- **cancel-in-progress** — true on a work branch, false on `main`.

## What I saw

| | Run |
|---|---|
| cancelled | _TODO_ |
| the push that cancelled it | _TODO_ |

_TODO: where the cancelled run was when it stopped._

## Why cancelling that one was safe

_TODO_
