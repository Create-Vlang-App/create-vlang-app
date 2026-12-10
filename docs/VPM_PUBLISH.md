# VPM publish

## Goal

`v install create-vlang-app` after GitHub Release `create-vlang-app@X.Y.Z`.

## Current status (0.2.3)

- **Primary install path (interim):** `curl|sh` via [`scripts/install.sh`](../scripts/install.sh) → GitHub Release binary (`create-vlang-app-linux-x86_64` + `SHA256SUMS`).
- **Hero URL:** `https://create-awesome-vlang-app.vercel.app/install.sh`
- **VPM registration:** `https://vpm.vlang.io/api/packages/create-vlang-app` currently returns `"404"`. All `v.mod` manifests (`0.2.3`) and release assets are ready, while registration on [vpm.vlang.io](https://vpm.vlang.io) / [vlang/vpm](https://github.com/vlang/vpm) remains blocked on external interactive maintainer approval. Until registered, document Release as the supported CI/install channel.

## Steps

1. Ensure `v.mod` name/version match the release.
2. Tag `create-vlang-app@X.Y.Z` and confirm Release assets exist.
3. Publish to VPM per upstream docs (account approval may block automation).
4. Verify: `v install create-vlang-app` then `create-vlang-app --version`.

## Blockers

If VPM registration is blocked on interactive approval, keep Release binaries as the interim primary install for CI (`cva-templates` `scripts/ci/install-cva-cli.sh`).
