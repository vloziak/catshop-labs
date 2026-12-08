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

I pushed two commits 15 seconds apart: `0308bed` (bonus 2) and then `1a0892a` (bonus 3).

| | Commit | Run | Result |
|---|---|---|---|
| cancelled | `0308bed` | https://github.com/vloziak/catshop-labs/actions/runs/46998807193 | **cancelled** after 16 s |
| the push that cancelled it | `1a0892a` | https://github.com/vloziak/catshop-labs/actions/runs/46998840939 | success |

Where the first run was: `build-and-test / test` had already passed, and `build-and-test / build`
was cancelled 2 seconds after it started, before checkout. So nothing was built or pushed:
`qa` was skipped and `promote` never ran. GitHub's message on the cancelled job:

```
Canceling since a higher priority waiting request for pipeline-lab-03-refs/heads/lab-03 exists
```

## Why cancelling that one was safe

- The newer run contains the older commit too, so nothing it would have checked went unchecked:
  the second run tested and built `0308bed`'s changes together with `1a0892a`'s.
- It was stopped before the push. Even if it had been stopped halfway through a push, the image
  is addressed by digest and only counts after QA through `promote`, so a half-finished run
  could not end up in `published.txt`.

## Where it would not be safe

On `main`, a run may be halfway through publishing the image that later labs deploy. There
`cancel-in-progress` is `false`: a newer run waits in the group instead of killing the older one.
