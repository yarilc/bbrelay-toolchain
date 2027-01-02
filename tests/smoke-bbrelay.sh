#!/usr/bin/env bash
# Offline smoke test for the bbrelay toolchain inside a sandbox session.
#
# Run inside a session started after --hull-toolchain add of the recipe, from
# any directory:
#   bash tests/smoke-bbrelay.sh
#
# Set BBRELAY_TOOLCHAIN_ROOT when the toolchain lives somewhere other than the
# default /toolchains/bbrelay (tests use it with a private extracted archive).
# The script checks the resolved CLI path and its version, runs `bbrelay init`
# and checks the six installed bbrelay skills, then takes one unit through all
# five roles on a temporary board and Git repository. It removes its temporary files.
set -Eeuo pipefail

fail() {
    printf 'bbrelay-toolchain smoke test: %s\n' "$*" >&2
    exit 1
}

work=''
cleanup() {
    local status=$?
    if [[ -n "$work" && -e "$work" ]]; then
        rm -rf -- "$work"
    fi
    if ((status == 0)); then
        printf 'bbrelay smoke test passed (bbrelay %s).\n' "${expected_version:-unknown}"
    fi
    exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

kit=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
toolchain_root=${BBRELAY_TOOLCHAIN_ROOT:-/toolchains/bbrelay}
recipe=$kit/recipes/bbrelay.json

[[ -d "$toolchain_root" ]] \
    || fail "the bbrelay toolchain is not in this session ($toolchain_root not found); build and register it on the host as README.md describes, then start a new session."
[[ -x "$toolchain_root/bin/bbrelay" ]] \
    || fail "the bbrelay CLI is missing from the toolchain ($toolchain_root/bin/bbrelay not found); build and register it on the host as README.md describes, then start a new session."

expected_version=$(python3 -c 'import json, sys; print(json.load(open(sys.argv[1], encoding="utf-8"))["version"])' \
    "$recipe") || fail "cannot read the expected version from $recipe."
expected_version_output="bbrelay $expected_version"

bbrelay_bin=$(command -v bbrelay 2>/dev/null || true)
[[ -n "$bbrelay_bin" ]] \
    || fail "bbrelay is not on PATH; the recipe is a default toolchain, so start a new session after --hull-toolchain add as README.md describes."
[[ "$bbrelay_bin" == "$toolchain_root/bin/bbrelay" ]] \
    || fail "expected bbrelay at $toolchain_root/bin/bbrelay, got: $bbrelay_bin (see README.md)."

version=$("$bbrelay_bin" --version 2>&1) || fail 'bbrelay --version failed.'
[[ "$version" == "$expected_version_output" ]] \
    || fail "expected $expected_version_output, got: $version (see README.md)."

work=$(mktemp -d "${TMPDIR:-/tmp}/bbrelay-smoke.XXXXXX") || fail 'cannot create a temporary directory.'
workspace=$work/workspace
files=$work/files
repo=$workspace/repo
mkdir -p "$workspace" "$files" "$repo"

git -C "$repo" init -q -b main
git -C "$repo" config user.name 'bbrelay smoke test'
git -C "$repo" config user.email 'bbrelay-smoke@example.invalid'
printf 'initial\n' > "$repo/initial.txt"
git -C "$repo" add initial.txt
git -C "$repo" commit -q -m 'Initial commit'

cd "$workspace"
"$bbrelay_bin" init >/dev/null

for folder in .agents/skills .claude/skills .rovodev/skills .vibe/skills; do
    for skill in coordinator planner runner verifier archiver leave; do
        for relative in SKILL.md agents/openai.yaml; do
            installed=$workspace/$folder/bbrelay-$skill/$relative
            shipped=$toolchain_root/share/bbrelay/skills/bbrelay-$skill/$relative
            [[ -f "$installed" ]] \
                || fail "bbrelay init did not install $folder/bbrelay-$skill/$relative."
            [[ -f "$shipped" ]] \
                || fail "the toolchain has no shipped skill file $shipped (see README.md)."
            cmp -s "$shipped" "$installed" \
                || fail "installed skill $folder/bbrelay-$skill/$relative differs from the toolchain's copy."
        done
    done
done

for skill in openspec-propose openspec-update-change openspec-apply-change \
             openspec-verify-change openspec-sync-specs openspec-archive-change; do
    mkdir -p "$workspace/.claude/skills/$skill"
    printf '%s\n' "stub $skill" > "$workspace/.claude/skills/$skill/SKILL.md"
done

joined_token=''
join_role() {
    local role=$1 output
    output=$("$bbrelay_bin" join "$role" --harness claude-code) \
        || fail "bbrelay join $role failed."
    joined_token=$(printf '%s\n' "$output" \
        | sed -n 's/^Session token: \([0-9a-f][0-9a-f]*\)$/\1/p' | head -n 1)
    [[ -n "$joined_token" ]] || fail "bbrelay join $role printed no session token."
}

join_role coordinator
coordinator=$joined_token
join_role planner
planner=$joined_token
join_role runner
runner=$joined_token
join_role verifier
verifier=$joined_token
join_role archiver
archiver=$joined_token

unit=smoke-unit
printf 'Smoke unit brief.\n' > "$files/unit-brief.md"
"$bbrelay_bin" unit add "$unit" --file "$files/unit-brief.md" \
    --as "coordinator:$coordinator" --repos repo --base main >/dev/null

assignment=''
assign_role() {
    local role=$1 output
    printf 'Smoke %s brief.\n' "$role" > "$files/$role-brief.md"
    output=$("$bbrelay_bin" assign "$role" --file "$files/$role-brief.md" \
        --as "coordinator:$coordinator") || fail "bbrelay assign $role failed."
    assignment=$(printf '%s\n' "$output" \
        | sed -n 's/.* as message \([0-9][0-9]*\)\.$/\1/p' | head -n 1)
    [[ -n "$assignment" ]] || fail "bbrelay assign $role printed no message number."
}

report_role() {
    local role=$1 token=$2 outcome=$3 text=$4
    printf '%s\n' "$text" > "$files/$role-report.md"
    "$bbrelay_bin" report "$outcome" --file "$files/$role-report.md" \
        --as "$role:$token" --assignment "$assignment" >/dev/null
}

assign_role planner
mkdir -p "$repo/openspec/changes/$unit"
printf '# Smoke change\n' > "$repo/openspec/changes/$unit/proposal.md"
report_role planner "$planner" "done" 'Planned the smoke unit.'

assign_role runner
git -C "$repo" switch -q -c "$unit" main
mkdir -p "$repo/src"
printf 'hello\n' > "$repo/src/greeting.txt"
git -C "$repo" add -A
git -C "$repo" commit -q -m "Implement $unit"
report_role runner "$runner" "done" 'Implemented the smoke unit.'

assign_role verifier
report_role verifier "$verifier" "pass" 'Verified the smoke unit.'

assign_role archiver
mkdir -p "$repo/openspec/changes/archive"
git -C "$repo" mv "openspec/changes/$unit" "openspec/changes/archive/2026-12-26-$unit"
git -C "$repo" commit -q -m "Archive $unit"
git -C "$repo" switch -q main
git -C "$repo" merge -q --no-ff "$unit" -m "Merge $unit"
report_role archiver "$archiver" "done" 'Archived the smoke unit.'

history=$("$bbrelay_bin" log --unit "$unit") || fail "bbrelay log --unit $unit failed."
grep -q "Unit $unit: archived" <<< "$history" \
    || fail "unit $unit did not reach archived: $history"
