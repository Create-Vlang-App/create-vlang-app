# Changelog

All notable changes to `create-vlang-app` are documented in this file.

## [0.2.4] - 2026-12-12

### Fixed

- Sanitize `<project-dir>` basenames into valid V module identifiers (`[a-z0-9_]+`) and substitute `name` in scaffolded `v.mod` manifests while preserving `dependencies`, `version`, `license`, `description`, `repo_url`, `subdirs`, and `capabilities` (#277).
- Harden `v.mod` parsing and rendering for multiline dependency lists, double-quoted fields, escaped single quotes, and hardlink-safe writes (#277).

## [0.2.3] - 2026-10-11

### Changed

- Release preparation for `0.2.3` with V 0.5.3 CI alignment and cross-platform distribution smoke checks (#267, #275, #276).
