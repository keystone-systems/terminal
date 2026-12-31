# Remove the legacy release job

Remove the release job that requires the missing static `RELEASE_TOKEN` and
runs the shared `release.mjs` script on pushes to `main`.
Keep GitHub mirroring through the existing OpenBao OIDC job.

Observability and product metrics are unaffected.
