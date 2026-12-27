#!/usr/bin/env bash
# Applies an official Mastodon release on top of our code, keeping our changes.
#   prepare-update.sh           newest release in our current series
#   prepare-update.sh v4.8.2    a specific newer release
# Changes are staged, not committed. Skips the GitHub files that we replaced or removed.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

UPSTREAM=${UPSTREAM:-https://github.com/mastodon/mastodon.git}
target=${1:-}
output() { if [[ -n ${GITHUB_OUTPUT:-} ]]; then echo "$1=$2" >> "$GITHUB_OUTPUT"; fi; }
fail() { echo "ERROR: $*" >&2; exit 1; }

[[ -z $(git status --porcelain --untracked-files=no) ]] || fail "commit or stash your changes first"

part() { grep -A1 "def $1\$" lib/mastodon/version.rb | grep -oE '[0-9]+'; }
series=$(part major).$(part minor)
current=v$series.$(part patch)

if [[ -z $target ]]; then
  target=$(git ls-remote --tags --refs "$UPSTREAM" "v$series.*" | sed 's|.*refs/tags/||' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -1)
  [[ -n $target ]] || fail "could not list Mastodon's releases"
fi
[[ $target =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "the version must look like v4.7.11"

if [[ $target == "$current" ]]; then
  echo "Already on the newest release, $current"
  output update false
  exit 0
fi
[[ $(printf '%s\n' "$current" "$target" | sort -V | tail -1) == "$target" ]] || fail "$target is older than $current"

echo "Updating $current to $target"
git fetch --quiet --depth=1 --no-tags "$UPSTREAM" \
  "+refs/tags/$current:refs/upstream/$current" "+refs/tags/$target:refs/upstream/$target"

output current "$current"
output target "$target"
output series "${target%.*}"
output new_series "$([[ ${current%.*} == "${target%.*}" ]] && echo false || echo true)"

skip=()
for path in workflows ISSUE_TEMPLATE .well-known renovate.json5 stale.yml codecov.yml; do
  skip+=(":(exclude).github/$path")
done

if ! git diff --binary --full-index "refs/upstream/$current" "refs/upstream/$target" -- . "${skip[@]}" |
  git apply --3way --index --whitespace=nowarn; then
  echo
  echo "Our changes conflict with $target in:"
  git diff --name-only --diff-filter=U
  fail "fix these by hand. See .github/UPDATING.md."
fi
output update true
