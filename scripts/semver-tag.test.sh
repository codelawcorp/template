#!/usr/bin/env bash
# Tests of scripts/semver-tag, each in a throwaway repository with a bare "origin" under a temporary folder.
# Run: scripts/semver-tag.test.sh  (exit 0 = every case passed)
set -euo pipefail
tool=$(cd "$(dirname "$0")" && pwd)/semver-tag
root=$(mktemp -d); trap 'rm -rf "$root"' EXIT
pass=0 fail=0
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t GIT_CONFIG_GLOBAL=/dev/null
unset GITHUB_STEP_SUMMARY

fresh() { # $1 case name, $2 tagFormat ("" = no .releaserc.yaml): a clone of an empty bare origin, cwd in it
  local d="$root/$1"; git init -q --bare "$d.git"; git clone -q "$d.git" "$d" 2>/dev/null; cd "$d"
  git checkout -q -b prod
  # The comment is the one 48 repositories carry; it once made the tool read "v${version}".
  if [[ -n "$2" ]]; then printf 'tagFormat: "%s" # default is v${version}\n' "$2" >.releaserc.yaml; git add .releaserc.yaml; fi
  git commit -q --allow-empty -m "chore: start"; git push -q origin prod
}
c() { git commit -q --allow-empty -m "$1" ${2:+-m "$2"}; git push -q origin HEAD:prod; git rev-parse HEAD; }
check() { # $1 description, $2 expected, $3 actual
  if [[ "$2" == "$3" ]]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL $1: expected [$2], got [$3]"; fi
}
remote_tag() { git ls-remote --tags origin "refs/tags/$1" | cut -c1-40; }

# 1. lead-ledger, 2026-12-13: three pushes while the first one's tests ran. Each CI run tags the commit it tested.
fresh behind '${version}'
c "feat: one" >/dev/null; "$tool" >/dev/null; check "first feat → 1.0.0" "1.0.0" "$(git describe --tags)"
a=$(c "feat(clients): a done step glows green"); b=$(c "fix(clients): optional verification"); h=$(c "feat: check again")
"$tool" "$a" >/dev/null
check "tested commit A gets 1.1.0 though prod moved on" "$a" "$(remote_tag 1.1.0)"
"$tool" "$b" >/dev/null; check "B (fix) → 1.1.1" "$b" "$(remote_tag 1.1.1)"
"$tool" "$h" >/dev/null; check "C (feat) → 1.2.0" "$h" "$(remote_tag 1.2.0)"

# 2. Runs out of order: C's run finishes first, then A's run finds A already inside 1.2.0 and adds nothing.
fresh order '${version}'
c "feat: base" >/dev/null; "$tool" >/dev/null
a=$(c "fix: a"); h=$(c "feat: c")
"$tool" "$h" >/dev/null; check "C first → 1.1.0 (holds A's fix too)" "$h" "$(remote_tag 1.1.0)"
out=$("$tool" "$a"); check "A after C: no tag" "semver-tag: ${a:0:7} is already in version 1.1.0: no new tag." "$out"
check "A after C: still one tag after 1.0.0" "2" "$(git ls-remote --tags origin | wc -l | tr -d ' ')"

# 3. Bump levels and types that make no tag.
fresh levels '${version}'
c "feat: base" >/dev/null; "$tool" >/dev/null
c "docs: words" >/dev/null; c "chore(ci): x" >/dev/null; c "refactor: y" >/dev/null
check "docs/chore/refactor → none" "" "$("$tool" --next)"
c "perf: faster" >/dev/null; check "perf → patch" "1.0.1" "$("$tool" --next)"
c "revert: undo x" >/dev/null; check "revert → patch" "1.0.1" "$("$tool" --next)"
c "feat(x): new" >/dev/null; check "feat → minor" "1.1.0" "$("$tool" --next)"
c "refactor(cli)!: renamed" >/dev/null; check "type! → major" "2.0.0" "$("$tool" --next)"
"$tool" >/dev/null
c "fix: z" "BREAKING CHANGE: the old flag is gone" >/dev/null; check "BREAKING CHANGE footer → major" "3.0.0" "$("$tool" --next)"
c "Feature without a type" >/dev/null; check "no type, still major from before" "3.0.0" "$("$tool" --next)"

# 4. Tag format: v from .releaserc.yaml, v from the newest tag when there is no config, v by default.
fresh vfmt 'v${version}'
c "fix: one" >/dev/null; "$tool" >/dev/null; check "tagFormat v → v1.0.0" "v1.0.0" "$(git describe --tags)"
c "fix: two" >/dev/null; check "next after v1.0.0" "v1.0.1" "$("$tool" --next)"
fresh noconf ''
git tag v4.2.0; git push -q origin v4.2.0; c "feat: x" >/dev/null
check "no config, newest tag v4.2.0 → v4.3.0" "v4.3.0" "$("$tool" --next)"
fresh plain ''
c "feat: x" >/dev/null; check "no config, no tag → v1.0.0" "v1.0.0" "$("$tool" --next)"
fresh mixed '${version}'
git tag v9.9.9; c "feat: x" >/dev/null
check "tagFormat \${version} ignores a stray v9.9.9" "1.0.0" "$("$tool" --next)"

fresh json ''
printf '{"tagFormat": "${version}"}\n' >.releaserc.json; git add .releaserc.json; c "feat: x" >/dev/null
check ".releaserc.json \${version} → 1.0.0" "1.0.0" "$("$tool" --next)"
fresh js ''
printf 'module.exports = { tagFormat: "v${version}" };\n' >release.config.js; git add release.config.js; c "feat: x" >/dev/null
check "release.config.js v\${version} → v1.0.0" "v1.0.0" "$("$tool" --next)"

# 5. Twice on the same commit: the second run adds nothing.
fresh twice '${version}'
c "feat: x" >/dev/null; "$tool" >/dev/null; "$tool" >/dev/null
check "two runs → one tag" "1" "$(git ls-remote --tags origin | wc -l | tr -d ' ')"

# 6. A race: another run pushed the same version for an earlier commit in between. The push is refused, the tags are
#    read again, and this commit gets the next version.
fresh race '${version}'
c "feat: base" >/dev/null; "$tool" >/dev/null
a=$(c "fix: a"); h=$(c "fix: b")
other="$root/race-other"; git clone -q "$root/race.git" "$other"; (cd "$other" && "$tool" "$a" >/dev/null)
git tag -d 1.0.1 >/dev/null 2>&1 || true
out=$("$tool" "$h" 2>&1); check "race: B gets 1.0.2 after A took 1.0.1" "$h" "$(remote_tag 1.0.2)"

# 7. A push that cannot succeed (no such remote) fails red, never green.
fresh nopush '${version}'
c "feat: x" >/dev/null
if SEMVER_TAG_REMOTE=nowhere "$tool" >/dev/null 2>&1; then check "unreachable remote → exit 1" 1 0; else check "unreachable remote → exit 1" 1 1; fi

echo "semver-tag tests: $pass passed, $fail failed"
[[ $fail == 0 ]]
