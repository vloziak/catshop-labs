# Regression: a partner that answers slowly

## What I saw in lab 1

In the WireMock bonus I added a `SLOW-1` stub that replies after 5 seconds. The app gave up
after its own 2 seconds and answered:

```
$ curl localhost:8080/price/SLOW-1
{"detail":"HTTPConnectionPool(host='partner', port=8080): Read timed out. (read timeout=2.0)","error":"ReadTimeout",...}   HTTP 502
```

That `502` after 2 s is only there because `app.py` passes `timeout=PARTNER_TIMEOUT` to
`requests.get`. Without it a slow partner holds every `/price` request open for as long as the
partner likes, and the worker threads fill up behind it.

## The case that guards it

`test_price_answers_within_the_partner_timeout` in `qa/test_scenarios.py` times `/price/MK-II`
against the published image and fails if the answer takes 4 s or more. It runs in both matrix
rows: without the partner it expects a fast `502`, with the partner a fast `200`.

## The check to require

To block a merge on it, a branch rule on `main` would list the required checks
`qa / qa (default)` and `qa / qa (partner)`. Each name is the caller job `qa` plus the matrix
job's `name:`, so renaming either job changes the check, and the rule must change with it.
