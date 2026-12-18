# catshop-labs — vloziak

A small Flask shop for cats, taken in six labs from a container on a laptop to two environments on
the course server that are built once, promoted by digest, gated by a human and observed by a
scraper. This part of the README describes what is in the repository **today** and how it works.
Everything under "The course's README" further down is the course's own text, unchanged.

**Live now:** <https://grizik.tech/vloziak/integration/> and <https://grizik.tech/vloziak/prod/>

---

## 1. Where things are

| Folder | What it holds | Workflow that runs it |
|---|---|---|
| `lab-01/` | The app in a two-stage image (non-root user `10001`), Postgres 16 with a healthcheck and a WireMock partner, wired in `compose.yaml`. Only the app's port is published, and only on `127.0.0.1:8080`. Postgres and the partner sit on an `internal` network with no route out. | `lab-01.yml` (course checks) |
| `lab-02/` | Unit tests (`pytest`) and a slim image. On every push the tests run, then the image is pushed to `ghcr.io/vloziak/catshop-lab-02:sha-<commit>` with a registry build cache, and the step summary prints the immutable `…@sha256:` reference. Pull requests run the tests only. | `publish-lab-02.yml` |
| `lab-03/` | The same app, with the pipeline split into reusable workflows: `_build-and-test.yml` (tests, then build and push once, outputs the digest), `_qa.yml` (pulls **that digest** and runs the QA suite against a real stack in two profiles, `default` and `partner`), then `promote` writes the QA-approved digest to `published.txt`. | `pipeline-lab-03.yml` |
| `lab-04/` | Terraform for one stack on the course server: a network, a Postgres volume, two web copies from one `count`, an nginx in front. The database password comes from `random_password`; state lives on the course's `http` backend as `lab-04`. | `lab-04.yml` |
| `lab-05/` | **What runs today.** One image, two environments (`integration`, `prod`) and a front door, in three Terraform roots that share one module. | `lab-05.yml` |
| `lab-06/` | Documents only: `QUERIES.md` (three PromQL queries and their answers) and `obs/`, a VictoriaMetrics + Grafana to run on a laptop. Lab 6 changed the app and the nginx templates inside `lab-05/`; it deploys nothing of its own. | `lab-06-check.yml` (course checks) |

Mine: `publish-lab-02.yml`, `pipeline-lab-03.yml`, `_build-and-test.yml`, `_qa.yml`, `lab-05.yml`.
The course's: `lab-01.yml`, `lab-02.yml`, `lab-03.yml`, `lab-05-check.yml`, `lab-06-check.yml` and
`pr-complete.yml` are checks that read my files and my running stack and change nothing; `lab-04.yml`
is the course's deploy workflow for lab 4, which I point at my own Terraform and state.

---

## 2. What runs today: `lab-05/`

```
lab-05/
├── app/                  the application and its Dockerfile (used by lab 5 and lab 6)
├── modules/stack/        ONE environment: network, Postgres, 2 app copies, an nginx proxy
├── envs/integration/     a Terraform root that calls the module for integration
├── envs/prod/            a Terraform root that calls the module for prod
└── edge/                 a Terraform root for the front door: the one published port
```

```
              internet ──> Caddy (course) ──> 127.0.0.1:20031
                                                   │
                                          catshop-edge (nginx)
                                     /integration/ │ /prod/
                          ┌────────────────────────┴───────────────────────┐
              catshop-integration-proxy                          catshop-prod-proxy
                 │               │                                │               │
      integration-app-0  integration-app-1               prod-app-0       prod-app-1
                 └──── catshop-integration-db                    └──── catshop-prod-db
                       (own network, own volume)                       (own network, own volume)
```

- **Each environment is its own** `internal` network, its own Postgres with its own volume, two copies
  of the app and a proxy that joins the edge network. Destroying one cannot touch the other.
- **The front door is separate** (`edge/`, state `lab-05-edge`) because it owns the only published
  port. Its nginx resolves `catshop-<env>-proxy` per request through Docker's DNS
  (`resolver 127.0.0.11`), so it starts even when an environment does not exist yet, and answers
  `502` for that environment instead of refusing to start. An unknown prefix is a `404 "no such environment"`.
- **Three states, three locks:** `lab-05-edge`, `lab-05-integration`, `lab-05-prod`, all on the
  course's `http` backend. The backend address is not in any file; the workflow passes it with
  `-backend-config` from the `catshop-state` action. No state file is ever committed
  (`lab-05/.gitignore`).
- **The image is only accepted by digest.** `modules/stack/variables.tf` has a `validation` that
  rejects anything that is not `…@sha256:<64 hex>`, so a tag cannot be deployed even by mistake.

### What differs between the two environments, and where it comes from

| | integration | prod | Where it is set |
|---|---|---|---|
| `DB_PASSWORD` | its own random value | its own random value | GitHub Environment **secret** |
| `APP_SECRET` | its own random value | its own random value | GitHub Environment **secret** |
| `CAT_GREETING` | `meow from integration` | `meow from prod` | GitHub Environment **variable** |
| `LOG_LEVEL` | `debug` | `info` | `envs/<env>/main.tf` |
| `CATS_PER_PAGE` | 5 | 3 | `envs/<env>/main.tf` |
| who can deploy | any run | a required reviewer (me), only from `main` | Environment protection rules |
| image | the same digest | the same digest | the `resolve` job |

`/<env>/ready` shows a hash of the configuration and fingerprints (first 12 hex of sha256) of the
two secrets, so anyone can check that the environments differ without seeing a secret.

---

## 3. The pipeline: `.github/workflows/lab-05.yml`

```
build ──> resolve ──> edge ──> integration ──> prod
```

| Job | What it does |
|---|---|
| `build` | Builds `lab-05/app` **once**, pushes `ghcr.io/vloziak/catshop-lab-05:sha-<commit>`, passes the commit in as `GIT_SHA` so `/version` can name it. Skipped when a digest is given by hand (rollback). |
| `resolve` | Asks the registry for the digest of what was pushed and checks it matches what `build` reported. From here on the image is only named `…@sha256:…`. |
| `edge` | Gets a one-hour SSH certificate over GitHub OIDC (`catshop-cert`), the state credentials (`catshop-state`), and applies `edge/`. On a pull request it only plans. |
| `integration` | Environment `integration`. Applies `envs/integration` with that environment's secrets and the digest, then polls `/integration/version` until it reports that digest and `/integration/ready` says `ready: true`. |
| `prod` | Environment `prod`: **waits for my approval**, only from `main`. Applies `envs/prod` with the **same digest** and prod's own secrets, then makes the same check. Never runs on a pull request. |

- **Triggers:** a push to `main` that touches `lab-05/**` or the workflow (except `lab-05/PROMOTION.md`),
  a pull request (build, resolve and plans only), or a manual run.
- **One at a time:** `concurrency: lab-05-space`, `cancel-in-progress: false`. Every run in the
  repository shares one port and three states, and cancelling a Terraform apply halfway would leave
  a lock held.
- **No stored credentials.** The SSH certificate and the state credentials are minted per run from
  GitHub's OIDC token and expire within the hour. GHCR is read with the run's own `GITHUB_TOKEN`
  (`registry_auth` in the Docker provider), so the package can stay private.
- **Pinned versions.** Terraform 1.9.8 in CI, provider `kreuzwerker/docker` `3.9.0` with committed
  `.terraform.lock.hcl` in every root; base images by explicit tag (`python:3.12.7-slim`,
  `postgres:16-alpine`, `nginx:1.27-alpine`).

### Doing things by hand, without doing anything by hand

Everything below is a button in GitHub, not a command on the server.

| I want to… | Do this |
|---|---|
| **roll back** | Actions → `lab-05` → Run workflow, put an earlier digest in **digest**. `build` is skipped and that digest goes through integration to prod (prod still asks for approval). Earlier digests are in `lab-05/PROMOTION.md`, the step summaries and the deployments page. |
| **start clean** | the same, with **clear_space** ticked: every container and volume in my space is removed first, so both databases are created again (needed after changing `DB_PASSWORD`, because Postgres only reads it when the volume is new). |
| **check nothing drifted** | the same, with the current digest and nothing ticked: all three applies should say `No changes. Your infrastructure matches the configuration.` |
| **see what is deployed** | <https://github.com/vloziak/catshop-labs/deployments>, or `/<env>/version` |

> **Do not run lab 4's deploy now.** It publishes on the same port as lab 5's front door and would
> fail with "port is already allocated" (or take the port if lab 5 were gone).

---

## 4. Observability (lab 6)

| | |
|---|---|
| **Metrics** | Each app copy serves `/metrics`: `app_requests_total{route,status}`, `app_errors_total{route}` (5xx only), `app_request_seconds{route}` (histogram, buckets `1ms 2.5ms 5ms 10ms 50ms 250ms 3s`), and process memory/CPU. `route` is the Flask rule, never the raw path; anything unmatched is `unmatched`. No label can grow without end — `request_id` is deliberately **not** a label. |
| **One target per copy** | The environment proxy has `/metrics/0`, `/metrics/1`, … generated from the same list as its upstream, so raising `replicas` adds a route. `/metrics` through the load balancer is a 404. |
| **Closed to the internet** | The front door answers `/<env>/metrics…` with `403` when the request carries `X-Forwarded-For` (everything that came through Caddy) and serves it otherwise (the course's scraper on loopback). |
| **Logs** | Every line on stdout is one JSON object: `ts`, `level`, `msg`, `request_id`, `env`, `instance`, plus fields. The id is the incoming `X-Request-ID` (kept by the front door) or a new one, and it comes back in the response header, so one request is one `grep` across both copies. Logs stay on the server (`docker logs`). |
| **Where to look** | <https://grizik.tech/obs/vmui/> with `{student="vloziak"}`; the scraper's own view: <https://grizik.tech/obs/api/v1/targets>. Queries with answers: `lab-06/QUERIES.md`. |
| **On purpose** | `/<env>/boom` answers `500`, to see the error counter move. |

---

## 5. Checking it from anywhere

```bash
curl https://grizik.tech/vloziak/integration/health          # ok
curl https://grizik.tech/vloziak/prod/version                # the digest prod runs
curl https://grizik.tech/vloziak/integration/ready           # config hash and secret fingerprints
curl https://grizik.tech/vloziak/prod/whoami                 # which copy answered (run it twice)
curl -i https://grizik.tech/vloziak/prod/metrics/0           # 403: not for the internet
curl -i -H 'X-Request-ID: hello' https://grizik.tech/vloziak/prod/cats   # the id comes back
```

## 6. Running it on a laptop

```bash
cd lab-01 && cp .env.example .env && docker compose up --build     # lab 1's stack on 127.0.0.1:8080
cd lab-02 && pip install -r requirements.txt -r requirements-dev.txt && pytest tests -q
cd lab-06/obs && docker compose up                                 # VictoriaMetrics :8428, Grafana :3000
```

The lab 5 Terraform roots are meant to run in CI: they need the course's certificate and state
credentials, which only a workflow run can mint.

---

## 7. Security, in one place

- **No credential in any file or in the history.** Database passwords and app secrets live only in
  GitHub Environments; the server and the state are reached with per-run OIDC credentials; GHCR with
  the run's `GITHUB_TOKEN`. `.env` files are ignored (root `.gitignore`, `lab-05/.gitignore`); only
  `.env.example` with a placeholder is committed.
- **State is remote and locked**, on the course's backend, never committed. It does hold the
  database passwords in clear text (Terraform state always does), which is why it is not in git.
- **Deployments are by digest**, validated in Terraform; the thing QA or integration tested is the
  thing prod runs.
- **prod is gated by a human** (required reviewer) and a branch policy (`main` only).
- **Least privilege in workflows:** `contents: read` by default; `packages: write` only for the job
  that pushes the image; `packages: read` for the jobs that pull it; `id-token: write` only for the
  three jobs that talk to the server.
- **Containers have memory limits** (app 96 MiB, Postgres 128 MiB, each nginx 32 MiB), the app
  runs as a non-root user (`10001`), and the databases are on `internal` networks with no published port.

## 8. Known limits, honestly

- The app runs on Flask's development server (one process, threads), which keeps in-memory metrics
  simple but is not a production server.
- `postgres` and `nginx` are pinned by tag, not by digest, so the two environments are not
  guaranteed to run identical bytes of those.
- Clearing the space deletes both databases; there are no backups.
- The course server is a single point of failure, and GitHub's runners sometimes cannot reach it at
  all (`curl: (28) Failed to connect to grizik.tech port 443`); re-running the failed job fixes it.
- The metrics are closed at my front door, but the course's `vmui` shows them to anyone.

---

## The course's README

One repository. One folder per lab. Every lab lands here, so by December this repo *is* your
portfolio: a commit history that shows an application going from a laptop to production.

A folder appears when its lab is announced. Each one arrives with the application and its fixtures
already in it — what is **missing** from a lab folder is the work, and that is what you write.

| Folder | What it is | Due | Points |
|---|---|---|---|
| `lab-01/` | containers and the image | **Thu 12 Nov** | 10 |
| `lab-02/` | test, build, publish | **Wed 25 Nov** | 10 |
| `lab-03/` | a pipeline that does not repeat itself | **Wed 2 Dec** | 10 |
| `lab-04/` | infrastructure as code, on the course server | **Fri 12 Dec** | 10 |
| `lab-05/` | two environments, one artifact | **Wed 16 Dec** | 10 |
| `lab-06/` | make it say how it is doing | **Fri 18 Dec** | 10 |
| `lab-06/` **· the milestone** | the six labs, read as one thing | **Fri 18 Dec** | **40** |
| | | | **100** |

All deadlines 23:59 Kyiv. Titles and dates can both move while the course is running; this
table is the one that is right, and each lab's own `ASSIGNMENT.md` repeats it.

**There is no separate final.** Lab 6 is the milestone project: 10 points as a lab, and 40 more for
what the other five already built — one pipeline that goes from a commit to two running
environments, the answers you wrote in six pull requests, and the setup judged as a whole. It asks
for no new work. `lab-06/ASSIGNMENT.md` section 3 is the whole rubric, and it is worth reading in
week one rather than in the last week, because almost everything it scores is something you either
did or did not do along the way.

**Bonuses are on top.** Every lab carries them, none of them can cost you marks, and across six labs
they are the cheapest points available.

**Labs overlap.** An earlier one is still open when the next appears — that is slack for a bad week,
not extra work. The content is serial, so putting one off blocks the next.

---

## Setting your repository up — once

**1 · Make your own copy.** Click **Use this template → Create a new repository** on
[catshop-labs](https://github.com/kse-ci-cd-basics-course/catshop-labs). Name it whatever you like.
Keep it public, or add me as a collaborator if you make it private.

**2 · Send me the URL.** Once, at the start. Every lab after this is a pull request in that same repo.

**3 · Add this repository as `upstream`**, so you can pull each new lab folder when it opens:

```bash
git remote add upstream https://github.com/kse-ci-cd-basics-course/catshop-labs.git
git pull upstream main --allow-unrelated-histories    # first time only
git pull upstream main                                # every lab after that
```

---

## How a lab is passed

**1 · A lab opens at the lecture.** The folder appears, and its `ASSIGNMENT.md` tells you the
sections, what each one is checked on, and what has to go in the pull request.

**2 · Work on a branch named after the lab.**

```bash
git switch -c lab-01
```

**3 · Push. The pipeline grades you.** Every lab has its own workflow, which runs only when that
lab's folder changes. You get one named check per section:

```
✓ section · dockerfile          17 checks
✓ section · hardening           15 checks
✓ section · compose             18 checks
– section · wiremock (bonus)    never fails the build
```

Click any check to see the table: every check that passed, every one that failed, and why. **That
table is the whole rubric — there is nothing hidden behind it.** Push early and push often; the
pipeline is how you find out where you stand, and it costs you nothing to run.

**4 · Open a pull request when you are ready** — from your `lab-01` branch into **`main` of your own
repository**. Not into the course repository; check the base before you click. The template asks you
for three things, and each is worth marks:

- the **alternatives** you considered, and the price of the one you chose
- the **measurements** the assignment asked for — build times, image sizes, the error text
- your **AI-tool disclosure**: which tool, what you asked, how you changed the output

**Keep each answer to one or two lines.** These are read as evidence, not as an essay — the numbers
and the one-line reason are what earn the marks, and padding does not. A pull request with an empty
template section is sent back automatically, before anyone reads it.

**5 · Hand it in.** Open a submission issue in
[catshop-submissions](https://github.com/kse-ci-cd-basics-course/catshop-submissions/issues/new/choose)
with the pull request URL. **Opening that issue is what submits the lab, and its timestamp is your
submission time** — I do not watch your repository, so a pull request nobody told me about is not a
submission.

**6 · I review the diff**, not a grade in a spreadsheet. Reply to the comments. One resubmission is
allowed within a week of the review.

**7 · Merge it.** The folder is then frozen. A later lab never edits an earlier lab's folder, which
is why its checks keep passing for the rest of the course.

---

## How it is marked

| | Decided by |
|---|---|
| **Correctness** | the required sections are green |
| **Engineering quality and reasoning** | the pull request: alternatives, price, readable configuration, no secrets where they do not belong |
| **Automation and reproducibility** | it works from code, on a clean machine, not from steps you performed by hand |

Half the mark is the automated checks. A **red required section** costs correctness marks; a **bonus
section** runs with `continue-on-error`, so it can only ever add.

Two things score zero regardless of how green the checks are:

- **a committed `.env`** — the checks read your git *history*, not just your working tree. A secret
  that was ever committed is a leaked secret. Remove it and rotate the value.
- **configuration you cannot explain.** Copying from documentation, a blog post or a classmate is
  fine and is part of the real job — *when you name the source in the pull request and can explain
  every line*. Submitting configuration whose behaviour you cannot explain is not.

After the deadline, the maximum for that lab is 80% of its points.

---

## Where to look things up

**[catshop-examples](https://github.com/kse-ci-cd-basics-course/catshop-examples)** has the same
application built one step at a time: a Dockerfile, then the build cache measured across eight
scenarios, then multi-stage, then Compose, then Postgres, then a stubbed partner API, then closed
networks. Each step has its own README with the commands and the expected output.

**Read it, run it, diff the steps against each other.** The folder layout differs from yours and the
measurements come from a different machine, but every mechanism you need is demonstrated there with
its output shown.

```bash
diff -ru -x README.md -x .env 2-compose-postgres-no-volume 3-compose-postgres-volume
```

That diff is persistence, entire: one mount and one `volumes:` key.

---

## Before you push

```bash
cp lab-01/.env.example lab-01/.env     # never commit .env
git check-ignore lab-01/.env           # must print the path. If it prints nothing, stop
```
