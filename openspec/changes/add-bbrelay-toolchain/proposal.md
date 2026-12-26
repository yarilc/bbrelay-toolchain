# Proposal

## Why

bbrelay coordinates several agent harness sessions on one workspace through a
turn-based blackboard on the file system. It is an independent project in its
own repository, `bbrelay`, whose change `add-bbrelay` defines the CLI, the
board, the cycle, the role skills and the release archive.

In the Hull wrappers every harness session runs in its own container, so
`bbrelay` must be on `PATH` in every session of every wrapper, at the same
version, without per-session setup. Toolchain kits bring tools into the
shared sandbox toolchain library this way, and this kit does it for bbrelay.

## What Changes

- One architecture-independent schema 2 recipe, `recipes/bbrelay.json`, with
  `default: true`. Its only source is the bbrelay release archive, fetched
  over HTTPS from the bbrelay GitHub release and pinned by version and
  SHA-256. `--hull-toolchain add` downloads and verifies it, so the operator
  keeps no local archive.
- `build.sh` and `build.ps1`, which install the committed recipe in a private
  directory outside the kit and print the `--hull-toolchain add` command. They
  download nothing and pack nothing.
- A pin verification for every pinned bbrelay release: the asset's SHA-256 as
  downloaded, the same archive rebuilt from the tag, and the admission record.
- The recipe check against hull-core, a session smoke test, a README for
  operators, and the release files that every kit carries, with the `.github/`
  copies from hull-core `kit-ref-8`.

## Capabilities

### New Capabilities

- `bbrelay-toolchain`: the recipe and its pinned bbrelay release, the pin
  verification record, the build scripts and where they install the recipe,
  the recipe check against hull-core, the session smoke test, the operator
  documentation and the kit release files.

### Modified Capabilities

None. The repository has no specs yet.

## Impact

- New repository content: `recipes/`, `build.sh`, `build.ps1`, `tests/`,
  `docs/validation.md`, `README.md`, `AGENTS.md`, `CLAUDE.md`, the release
  files and the `.github/` copies from hull-core `kit-ref-8`.
- Sessions: a default toolchain adds the `bbrelay` command to `PATH` in every
  new session of every wrapper. It needs the runtime image's `python3`, which
  all seven images ship, and `git` for the handover checks.
- Workspace: unchanged by the kit. `bbrelay init`, run by the operator, writes
  `.bbrelay/` and the role skills, as the bbrelay change describes.
- Host prerequisites: Python 3.9 or later for the build scripts, and HTTPS
  access to GitHub when `--hull-toolchain add` or `restore` runs.
- Depends on:
  - hull-core `kit-ref-8`, whose `.github/` copies, adopted in task 1.3,
    include the privacy check that already holds the kit's public baseline;
  - the bbrelay release `v0.1.0`, published by the `bbrelay` repository
    before the recipe can pin it (tasks group 2).
- Out of scope:
  - the bbrelay CLI, its skills and its release archive, which belong to the
    `bbrelay` repository;
  - a recipe for hosts without access to GitHub;
  - the hull-core family change that adds the kit to the parity tools, the
    toolchain table and the update inputs, and that records the admission
    rule for bbrelay releases before `1.0.0` (tracked as workflow follow-up).
