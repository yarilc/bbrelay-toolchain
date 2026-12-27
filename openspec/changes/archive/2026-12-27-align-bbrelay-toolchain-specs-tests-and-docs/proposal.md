# Proposal

## Why

hull-core's "Kit release version" makes the kit version independent of the upstream versions that its recipes pin. Yet `tests/test_readme.py` asserts that `VERSION` equals the pinned bbrelay version, and `tests/test_build_sh.py` expects the committed recipe to report the kit version. Both pass today only because both versions are `0.2.0`: a kit-only release, such as kit `0.2.1` pinning bbrelay `0.2.0`, fails them. The README's rollback step registers "its previously generated recipe", which the upgrade's build has already replaced in the default recipe directory. The kit spec omits the relocation refusal that both build scripts implement. It also says that every successful build prints the registration command, although `--no-register-hint` suppresses it.

## What Changes

- `tests/test_readme.py` checks the kit release, through `VERSION`, and the bbrelay pin, through the recipe, separately. A new test shows that a README whose kit archives name another version still passes the pin checks.
- `tests/test_build_sh.py` takes the bbrelay version of its fixture recipe and of the committed recipe from `recipes/bbrelay.json`. Only the release directory name of the kit keeps `VERSION`.
- `README.md` says that the kit release version is independent of the pinned bbrelay version. Its rollback step builds the previous kit release again before `--hull-toolchain add`, since every build writes the same `bbrelay.json` in the default recipe directory. It registers a saved recipe directly only when that recipe was written to another `--recipe-dir` or `-RecipeDir`, or copied. `tests/test_readme.py` checks both texts.
- The `bbrelay-toolchain` spec gains these requirements:
  - the relocation refusal of a kit outside a subdirectory;
  - the refusals of an untrusted build location;
  - the `--no-register-hint` and `-NoRegisterHint` output;
  - the independence of `VERSION` from the pin;
  - the rollback and version texts of the README.
- `CHANGELOG.md` gets `### Fixed` entries under `## [Unreleased]`, and `docs/validation.md` gets a record.
- `build.sh`, `build.ps1`, `recipes/bbrelay.json`, `VERSION`, `release.json`, `release-smoke.json`, the `.github/` reference copies and the other tests do not change.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `bbrelay-toolchain`:
  - adds "Build stops for a kit outside a subdirectory" and "Build refuses untrusted locations";
  - adds "README separates the kit and bbrelay versions" and "Rollback builds the previous kit release";
  - modifies "Registration commands" for the hint options;
  - modifies "Kit release files" for a `VERSION` independent of the pin.

## Impact

- Tests: `tests/test_readme.py` and `tests/test_build_sh.py`. No test is removed. The only assertion removed is the equality of `VERSION` with the pin; every other assertion keeps its meaning or checks the recipe instead of `VERSION`.
- Docs: `README.md`, `CHANGELOG.md`, `docs/validation.md`, `openspec/specs/bbrelay-toolchain/spec.md` (at archive).
- No script, recipe, release or shared file changes, and no new dependency.
