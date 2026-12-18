# Cache: cold vs warm

| Run | test | publish | image build step | total |
|---|---|---|---|---|
| cold (attempt #1, no cache yet) | 11 s | 52 s | 32 s | 70 s |
| warm (attempt #2, Re-run all jobs) | 10 s | 27 s | 8 s | 45 s |

The image build got faster (32 s → 8 s) because the Docker layer cache in GHCR (`buildcache`, `mode=max`) let BuildKit reuse the builder stage instead of running `pip install` again; the pip cache in `test` saved almost nothing, since three small packages download in about a second anyway.
