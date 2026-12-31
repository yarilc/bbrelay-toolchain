# Proposal

## Why

The adoption of `kit-ref-9` moved this kit's tests to the renamed `hull` monorepo, but the main spec still says that they use a sibling `hull-core` checkout. `hull`'s shared memory lists that drift as an open item. The kit also lags behind bbrelay `0.3.0`, the release it pins:

- That release installs six bbrelay skills, the five role skills and `bbrelay-leave`. The smoke test checks only the five role skills, and its test fixture installs only those.
- `README.md` and the spec still speak of the "role skills".
- `README.md` asks for a running Podman Machine on macOS and Windows, although the wrappers start and stop `hull` themselves.
- `README.md` tells only Windows operators what to do after the machine is recreated, and says nothing about networks that re-sign TLS.
- The `hull-core` name is still used for the monorepo in one build docstring and in `README.md`.
- `CHANGELOG.md` and `docs/validation.md` do not record the `kit-ref-9` adoption.

## What Changes

- **Main spec:**
  - "Recipe passes the hull-core recipe check" becomes "Recipe passes the hull recipe check", and names the sibling `hull` checkout.
  - "Kit release files" says that `hull` requires those files.
  - "Session smoke test" names the six bbrelay skills.
  - A new requirement covers the README's machine, recreation and TLS notes.
  - The Purpose names the bbrelay skills. OpenSpec deltas cannot carry a Purpose, so a task edits it directly in the main spec.
- **`tests/smoke-bbrelay.sh`:** checks that `bbrelay init` installed `bbrelay-leave`, as well as the role skills, in every skill folder, identical to the toolchain's copies.
- **`tests/test_smoke.py`:** the fixture CLI and toolchain follow bbrelay `0.3.0`: six skills, and the `bbrelay skills in …` line that `init` prints. A new test proves that the smoke test fails when `init` leaves out `bbrelay-leave`.
- **`build.sh`:** the `check_trusted_dir` docstring names `hull/setup/common.py`.
- **`README.md`:**
  - The lead names the seven Hull products.
  - The library paragraph says where the library and the recipe snapshots live on macOS and Windows.
  - The prerequisites cover networks that re-sign TLS.
  - The macOS and Windows sections ask for the `hull` machine instead of a running one, and both give the recreation steps.
  - The skill wording names the six bbrelay skills, and the maintainer note names `HULL_TEST_TMPDIR` and the skills that the smoke test checks.
- **`CHANGELOG.md`:** `## [Unreleased]` records `kit-ref-9` and these fixes.
- **`docs/validation.md`:** records the `kit-ref-9` adoption and this change, newest first, above the existing `v0.3.0` records.
- **Not changed:** `VERSION` (`0.3.0`), `.github/`, `tests/test_reference_copy.py`, `AGENTS.md`, `CLAUDE.md`, `release-smoke.json`, `recipes/` and the bbrelay pin.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `bbrelay-toolchain`:
  - "Recipe passes the hull-core recipe check" is renamed "Recipe passes the hull recipe check" and names `hull`.
  - "Kit release files" names `hull`.
  - "Session smoke test" requires the check of `bbrelay-leave`.
  - "README describes the hull machine and its recreation" is added.

## Impact

- Code: `tests/smoke-bbrelay.sh`, `tests/test_smoke.py` and the `build.sh` docstring. The recipe, the build output and the release archive's file list do not change. The smoke script ships in the archive, so the next kit release carries the stricter check.
- Docs: `README.md`, `CHANGELOG.md`, `docs/validation.md`, and the main spec through the delta and the direct Purpose edit.
- `openspec-toolchain` makes the same kind of alignment in its own change of this name.
- No dependency, release or pin changes. The README lines that `hull`'s inventory reads (`- release:` and `- archive:`) stay as they are.
