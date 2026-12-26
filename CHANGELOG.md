# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.0] - 2026-12-26

### Added

- `recipes/bbrelay.json`, a schema 2 default recipe pinning the `bbrelay` `0.1.0` release archive by HTTPS URL and SHA-256.
- `build.sh` and `build.ps1`, which check the committed recipe and install it unchanged in a private directory outside the kit, then print the `--hull-toolchain add` registration command.
- `tests/smoke-bbrelay.sh`, an offline session smoke test of `bbrelay init` and a unit through all five roles, and the operator `README.md` with installation, upgrade and rollback instructions.
