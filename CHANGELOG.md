# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.4.0] - 2027-01-02

### Changed

- Pin `bbrelay` to the `0.4.0` release archive (`bbrelay-0.4.0.tar`, SHA-256
  `8be736e5bc43d6c5cdcccc28473b2c3c689bbb3cb058bced993c28f9fa6ee8d0`),
  bringing Mistral Vibe (`mistral-vibe`) harness support and `.vibe/skills/`,
  working `bbrelay heartbeat` with status notes and coordinator `--stale` /
  exit code `5`, and the hardened worker wait loop.
- Updated `tests/smoke-bbrelay.sh` and `tests/test_smoke.py` to check
  `.vibe/skills/` alongside `.agents/skills/`, `.claude/skills/`, and
  `.rovodev/skills/`.
- Updated the release instructions in `README.md` for `0.4.0`.
- The shared release files (`.github/scripts/`, `.github/workflows/` and
  `tests/test_reference_copy.py`) moved from `kit-ref-8` to `kit-ref-9`, which
  follows the monorepo's rename from `hull-core` to `hull`.
- The recipe check tests now assemble `hull-core` from a `hull` checkout
  (`HULL_REFERENCE_DIR`, or else the sibling `hull`).

### Fixed

- `tests/smoke-bbrelay.sh` checks that `bbrelay init` installed
  `bbrelay-leave`, as well as the five role skills, identical to the
  toolchain's copies, and `tests/test_smoke.py` tests the six bbrelay skills
  and fails when `bbrelay-leave` is omitted.
- `README.md` and the spec name the six bbrelay skills (the five role skills
  and `bbrelay-leave`), the `hull` Podman Machine (instead of a running
  machine), its recreation steps on macOS and Windows, host CA trust in
  `--hull-setup` / `--hull-install`, the library and snapshot paths, and
  `HULL_TEST_TMPDIR`.
- The `check_trusted_dir` docstring in `build.sh` and the spec requirements
  name `hull` instead of `hull-core`.

## [0.3.0] - 2026-12-28

### Changed

- Pin `bbrelay` to the `0.3.0` release archive (`bbrelay-0.3.0.tar`, SHA-256
  `4559ff07e5073ee6a893a3d2736d50eccb12c695e1646b85aede8e892d353584`),
  bringing the `bbrelay-leave` skill, non-OpenSpec / merge-only unit
  contracts for the runner, verifier and archiver, and the
  `bbrelay log --follow` removal-race fix.
- Updated the release instructions in `README.md` for `0.3.0`.

### Fixed

- The README and `build.sh` tests no longer require the kit version in
  `VERSION` to equal the pinned bbrelay version, so a kit release can keep
  its bbrelay pin; `README.md` now says that the two versions are
  independent.
- The rollback steps in `README.md` build the previous kit release again,
  because every build replaces `bbrelay.json` in the same default recipe
  directory.

## [0.2.0] - 2026-12-27

### Changed

- Pin `bbrelay` to the `0.2.0` release archive (`bbrelay-0.2.0.tar`, SHA-256
  `e170831e661fe20a7693348f937d79177986030e17174522103a10bede2722f3`),
  adding board-wide `bbrelay log`, `bbrelay log --follow` (`-f`), and
  bbrelay's own CI and release verification.
- Updated the release instructions in `README.md` for `0.2.0`.

## [0.1.0] - 2026-12-26

### Added

- `recipes/bbrelay.json`, a schema 2 default recipe pinning the `bbrelay` `0.1.0` release archive by HTTPS URL and SHA-256.
- `build.sh` and `build.ps1`, which check the committed recipe and install it unchanged in a private directory outside the kit, then print the `--hull-toolchain add` registration command.
- `tests/smoke-bbrelay.sh`, an offline session smoke test of `bbrelay init` and a unit through all five roles, and the operator `README.md` with installation, upgrade and rollback instructions.
