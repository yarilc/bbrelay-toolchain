## RENAMED Requirements

- FROM: `### Requirement: Recipe passes the hull-core recipe check`
- TO: `### Requirement: Recipe passes the hull recipe check`

## MODIFIED Requirements

### Requirement: Recipe passes the hull recipe check
The kit tests SHALL run hull's recipe check on the committed recipe and on the recipe the build installs, using the checkout in `HULL_REFERENCE_DIR` or else the sibling `hull`. Without a checkout the tests SHALL skip with the reason. With `BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1` they SHALL fail instead.

#### Scenario: Reference checkout available
- **WHEN** the tests run with a hull checkout
- **THEN** the recipe check passes on every recipe

#### Scenario: Maintainer gate without a checkout
- **WHEN** `BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1` is set and no hull checkout is found
- **THEN** the recipe check tests fail, naming the missing checkout

### Requirement: Session smoke test
The kit SHALL provide `tests/smoke-bbrelay.sh` to run offline in a session with the toolchain registered. It SHALL check that `bbrelay` resolves inside `/toolchains/bbrelay/bin` and prints the recipe's version, run `bbrelay init` in a temporary workspace and check the six bbrelay skills it installs, the five role skills and `bbrelay-leave`, take a unit through all five roles on a temporary board and Git repository, and remove its temporary files.

#### Scenario: Smoke test in an offline session
- **WHEN** a developer runs `bash tests/smoke-bbrelay.sh` in an offline session with `bbrelay` registered
- **THEN** the five role skills and `bbrelay-leave` are installed, a unit goes from queued to archived, the script exits `0`, and no temporary file remains

#### Scenario: Toolchain missing
- **WHEN** the session has no `/toolchains/bbrelay`
- **THEN** the script exits nonzero, naming the toolchain and pointing to `README.md`

#### Scenario: Leave skill missing
- **WHEN** `bbrelay init` installs no `bbrelay-leave` skill, or one that differs from the toolchain's copy
- **THEN** the script exits nonzero, naming the `bbrelay-leave` file, and removes its temporary files

### Requirement: Kit release files
The kit SHALL carry the release files that hull requires of every toolchain kit: `VERSION`, `CHANGELOG.md`, `release.json` listing `tests/smoke-bbrelay.sh`, `release-smoke.json`, and byte-identical copies of the shared `.github/` files at a `kit-ref-N` tag, checked by `tests/test_reference_copy.py`. `VERSION` SHALL be independent of the pinned bbrelay version, and no kit test SHALL require the two to be equal.

#### Scenario: Reference copy check
- **WHEN** `tests/test_reference_copy.py` runs
- **THEN** every file under `.github/` matches the SHA-256 recorded for the pinned `kit-ref-N` tag

#### Scenario: Kit-only release
- **WHEN** `VERSION`, the README's kit archives, `CHANGELOG.md` and `release-smoke.json` move to `0.2.1` while the recipe keeps bbrelay `0.2.0`
- **THEN** the kit unit tests and `package_kit.py --check-version` pass

## ADDED Requirements

### Requirement: README describes the hull machine and its recreation
The macOS and Windows sections of `README.md` SHALL ask for the `hull` Podman Machine that a wrapper's setup creates, not for a running machine, because the wrappers start and stop it. They SHALL state that after the machine is recreated `--hull-toolchain restore` downloads and verifies the pinned bbrelay archive again from the saved recipe. The prerequisites SHALL tell operators on a network that re-signs TLS to enable host CA trust in the wrapper's setup.

#### Scenario: Stopped machine
- **WHEN** an operator reads the macOS or Windows prerequisites while `hull` is stopped
- **THEN** they ask for the `hull` machine that `--hull-setup` (or `--hull-install` on Windows) creates, and for no running machine

#### Scenario: Podman Machine recreated on macOS
- **WHEN** an operator reads the macOS section after recreating the Podman Machine
- **THEN** it says that `--hull-toolchain restore` downloads and verifies the pinned bbrelay archive again from the saved recipe

#### Scenario: Podman Machine recreated on Windows
- **WHEN** an operator reads the Windows section after recreating the Podman Machine
- **THEN** it says that `--hull-toolchain restore` downloads and verifies the pinned bbrelay archive again from the saved recipe

#### Scenario: Network that re-signs TLS
- **WHEN** an operator behind a TLS-intercepting proxy reads the prerequisites
- **THEN** they name host CA trust in `--hull-setup`, or in `--hull-install` on Windows, so that `add` and `restore` can download the archive
