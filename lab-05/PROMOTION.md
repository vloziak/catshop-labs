# Promotion

One image, built once, deployed to both environments.

**Digest:** `ghcr.io/vloziak/catshop-lab-05@sha256:309757e929a1046be6d5421604c552e39f39425f0e731bf35a20c5c3bfcd5285`
built from commit `e2b62284af0ce014992618bf8d693e340c384daf`.

**The run that put it there:** https://github.com/vloziak/catshop-labs/actions/runs/49893647520
(manual run on `main` with `clear_space`, prod approved by me; prod's first attempt could not reach the course server and was re-run).

| environment | deployment | URL | job |
|---|---|---|---|
| integration | `8612087775`, success | https://grizik.tech/vloziak/integration/ | https://github.com/vloziak/catshop-labs/actions/runs/49893647520/job/153762077682 |
| prod | `8612271543`, success | https://grizik.tech/vloziak/prod/ | https://github.com/vloziak/catshop-labs/actions/runs/49893647520/job/153767208931 |

Environments page: https://github.com/vloziak/catshop-labs/deployments

Both `/version` endpoints answered the same digest:

```
/integration/version {"digest":"sha256:309757e929a1046be6d5421604c552e39f39425f0e731bf35a20c5c3bfcd5285","env":"integration","sha":"e2b62284af0ce014992618bf8d693e340c384daf"}
/prod/version        {"digest":"sha256:309757e929a1046be6d5421604c552e39f39425f0e731bf35a20c5c3bfcd5285","env":"prod","sha":"e2b62284af0ce014992618bf8d693e340c384daf"}
```
