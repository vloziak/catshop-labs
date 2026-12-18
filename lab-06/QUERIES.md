# Queries

Asked on `https://grizik.tech/obs/vmui/` at 2026-12-18 21:34 UTC, a few minutes after both environments
were deployed at `sha256:2b4b95879f0bd14abbe5b8219a1e9853d6b55bfc27fb1668663ea675d595b8f4`
(commit `890dfa1`). Before asking I sent ~45 requests to each environment, `/boom` three times to
integration and once to prod, and one unmatched path to prod.

Every query sums over `copy`: there are two copies per environment, each counting in its own memory.

## 1 · Error rate by environment

```promql
sum by (env) (rate(app_errors_total{student="vloziak"}[5m]))
  /
sum by (env) (rate(app_requests_total{student="vloziak"}[5m]))
```

```
{env="integration"}  0.2857
{env="prod"}         0.1667
```

Both are the `/boom` requests I made on purpose over very little traffic, so the proportion is high.
The unmatched 404 on prod is in the denominator and not in the numerator.

## 2 · p95 latency from the histogram

```promql
histogram_quantile(0.95,
  sum by (le, env) (rate(app_request_seconds_bucket{student="vloziak"}[5m])))
```

```
{env="integration"}  0.2325
{env="prod"}         2.175
```

Prod is the worse one, and the number is mostly my buckets: it falls in the `0.25 … 3.0` bucket, and
`histogram_quantile` interpolates linearly inside it, so it says "somewhere between 250 ms and 3 s",
not "2.2 s". Integration's 0.23 is likewise interpolated inside `0.05 … 0.25`. With so few requests
in five minutes, one slow request (the first ones after a restart open the database connection)
is enough to move the p95 across a whole bucket.

## 3 · My own question: does the load balancer split traffic evenly between the two copies?

```promql
sum by (env, copy) (increase(app_requests_total{student="vloziak"}[5m]))
  / ignoring(copy) group_left
sum by (env) (increase(app_requests_total{student="vloziak"}[5m]))
```

```
{env="integration", copy="0"}  0.50
{env="integration", copy="1"}  0.50
{env="prod",        copy="0"}  0.40
{env="prod",        copy="1"}  0.60
```

The two environments answer differently. Integration is split exactly in half, prod 40/60. My
guess, not proven: round robin is even per request, but prod also got the health checks of its own
deploy and `proxy_next_upstream` sends a request that got a 502/503/504 to the other copy, so a few
requests during prod's restart went one way. Either way it is only visible because each copy is its
own target.

## What arrived

```promql
scrape_samples_scraped{student="vloziak"}
```

```
{env="integration", copy="0"}  69
{env="integration", copy="1"}  80
{env="prod",        copy="0"}  80
{env="prod",        copy="1"}  69
```

326 series for `{student="vloziak"}` in total.
