#!/usr/bin/env bash
#
# check-staleness.sh:  flag packages we install that look abandoned or broken upstream
#
# Collects every `brew install` in scripts/common and scripts/opt-in, then for each one:
#   - asks Homebrew's JSON API whether it still exists and is deprecated or disabled
#   - finds its GitHub repo (from the download URL or homepage) and checks when the default
#     branch last had a commit, and whether the repo is archived
#   - if it isn't on GitHub (GNU tools, closed-source apps, vendor download sites), dates the
#     current version instead: Homebrew commits each new release as "<name> <version>", so the
#     date of that commit in homebrew-core/homebrew-cask is when upstream last shipped
#   - for a third-party tap (owner/tap/name), reads the formula from the tap's repo for its
#     GitHub upstream, or else dates the formula's last change in the tap (taps change on release)
#
# Disabled or missing packages fail the check (they no longer install); a lookup that still
# fails after retries is a warning, not a failure. Deprecated, archived or stale packages (no
# commit in STALE_DAYS, or no release in RELEASE_STALE_DAYS) are warnings only: some finished
# tools are fine.
#
# Needs curl and jq. GitHub allows 60 unauthenticated API calls an hour and this makes about
# two per package, so set GITHUB_TOKEN (CI does; locally: GITHUB_TOKEN=$(gh auth token)).
# Release dates use GitHub's commit search, which allows 30 calls a minute with a token (10
# without), so those lookups are spaced out: about a minute for the packages not on GitHub.
#
# Arguments:
#   - optional package names to check only those, e.g. check-staleness.sh git-duet jq
#
# Environment variables:
#   - STALE_DAYS:         days without a commit before a warning (default 180)
#   - RELEASE_STALE_DAYS: days without a release before a warning, for packages not on
#                         GitHub (default 365)
#   - GITHUB_TOKEN:       GitHub token for the API (optional, but needed for a full run)
#

set -uo pipefail
cd "$(dirname "$0")/../.."

STALE_DAYS="${STALE_DAYS:-180}"
RELEASE_STALE_DAYS="${RELEASE_STALE_DAYS:-365}"
SEARCH_DELAY=6.1                          # commit search: 10 calls a minute without a token
[ -n "${GITHUB_TOKEN:-}" ] && SEARCH_DELAY=2.1   # 30 a minute with one
# One failed request (a reset connection, a 5xx) mustn't read as "missing": retry those.
# Without -f an HTTP error such as 404 isn't a curl error, so it comes back at once.
RETRY="--retry 3 --retry-all-errors --retry-delay 2 --max-time 30"

in_ci() { [ "${GITHUB_ACTIONS:-}" = true ]; }
warn() { if in_ci; then echo "::warning title=$1::$2"; fi; printf '  %-8s %-28s %s\n' WARN "$1" "$2"; }
fail() { if in_ci; then echo "::error title=$1::$2"; fi; printf '  %-8s %-28s %s\n' FAIL "$1" "$2"; failures=$((failures + 1)); }
ok() { printf '  %-8s %-28s %s\n' "$2" "$1" "$3"; }

github() {
  local auth=()
  [ -n "${GITHUB_TOKEN:-}" ] && auth=(-H "Authorization: Bearer $GITHUB_TOKEN")
  curl -sL $RETRY ${auth[@]+"${auth[@]}"} -H "Accept: application/vnd.github+json" "https://api.github.com/$1"
}

# Homebrew's JSON for KIND NAME, in $json. Returns 0 if found, 1 if Homebrew has no such
# package (HTTP 404), 2 if the API couldn't be read (a blip that outlasted the retries).
homebrew_json() {
  local resp
  resp=$(curl -sL $RETRY -w '\n%{http_code}' "https://formulae.brew.sh/api/$1/$2.json")
  http_code=${resp##*$'\n'}
  json=${resp%$'\n'*}
  [ "$http_code" = 200 ] && jq -e . <<< "$json" >/dev/null 2>&1 && return 0
  [ "$http_code" = 404 ] && return 1
  return 2
}

rate_limited() { jq -e '.message? // empty | test("rate limit")' <<< "$1" >/dev/null 2>&1; }

# Print "formula NAME" / "cask NAME" for every `brew install` in the install scripts.
# Lines that only print a command (echo/printf hints) are skipped, and quotes are dropped so
# an install inside a quoted command (e.g. one queued with post_install) still parses.
packages() {
  grep -hE '^[^#]*(^|[;&|[:space:]"'\''])brew install ' scripts/common/*.sh scripts/opt-in/*.sh |
    grep -vE '^[[:space:]]*(echo|printf)[[:space:]]' |
    sed -E 's/#.*//; s/.*brew install//; s/(\|\||&&|;|\||>).*//; s/["'\'']//g' |
    while read -r line; do
      kind=formula
      [[ " $line " == *" --cask "* ]] && kind=cask
      for word in $line; do
        case "$word" in -*|*'$'*) continue ;; esac
        echo "$kind $word"
      done
    done | sort -u
}

# Days since an ISO 8601 date. Only the date part is used: search results carry milliseconds
# and time-zone offsets, which jq's fromdateiso8601 rejects.
days_since() { jq -rn --arg d "${1:0:10}" '((now - ($d + "T00:00:00Z" | fromdateiso8601)) / 86400) | floor'; }

# Print the first GitHub "owner/repo" in the URLs on stdin, skipping Homebrew tap repos.
github_repo() {
  sed -nE 's#.*https?://github\.com/([^/"'\'' ]+)/([^/#?"'\'' ]+).*#\1/\2#p' |
    sed 's/\.git$//' | grep -v '/homebrew-' | head -1
}

# Report NAME's activity from GitHub repo REPO. Returns 1, printing nothing, if the repo or
# its commits can't be read, so the caller can try another source.
check_github() {
  local name=$1 repo=$2 info last age release
  info=$(github "repos/$repo")
  if rate_limited "$info"; then
    echo "GitHub API rate limit reached. Set GITHUB_TOKEN and run again." >&2
    exit 2
  fi
  [ -n "$(jq -r '.full_name // empty' <<< "$info")" ] || return 1
  repo=$(jq -r '.full_name' <<< "$info")   # follows renames
  if [ "$(jq -r '.archived' <<< "$info")" = true ]; then
    warn "$name" "GitHub repo $repo is archived"
    return 0
  fi

  last=$(github "repos/$repo/commits?per_page=1" | jq -r '.[0].commit.committer.date // empty' 2>/dev/null)
  [ -n "$last" ] || return 1
  age=$(days_since "$last")
  if (( age > STALE_DAYS )); then
    # Some repos only publish releases (prebuilt binaries such as adoptium/temurin*-binaries)
    release=$(github "repos/$repo/releases/latest" | jq -r '.published_at // empty' 2>/dev/null)
    if [ -n "$release" ] && (( $(days_since "$release") <= STALE_DAYS )); then
      ok "$name" active "$repo, last release ${release%%T*}"
      return 0
    fi
    warn "$name" "no commit in $age days ($repo, last ${last%%T*})"
  else
    ok "$name" active "$repo, last commit ${last%%T*}"
  fi
}

# Report NAME as active or stale from DATE, when SOURCE last saw a release.
report_release() {
  local name=$1 date=$2 source=$3 age
  age=$(days_since "$date")
  if (( age > RELEASE_STALE_DAYS )); then
    warn "$name" "no release in $age days ($source, last ${date%%T*})"
  else
    ok "$name" active "$source, last release ${date%%T*}"
  fi
}

# Print the date of the commit in Homebrew repo REPO that packaged VERSION of NAME, if any.
# Bumps are titled "name 1.2.3" (sometimes "name: update to 1.2.3" or "Update name to version
# 1.2.3"); casks drop the build number after a comma ("clion 2026.3" for "2026.3,263.7307").
homebrew_packaged() {
  local repo=$1 name=$2 version=$3 query res attempt
  query=$(jq -rn --arg q "repo:$repo \"$name $version\"" '$q | @uri')
  for attempt in 1 2 3; do
    sleep "$SEARCH_DELAY"
    res=$(github "search/commits?q=$query&sort=committer-date&order=desc&per_page=30")
    rate_limited "$res" || break
    sleep 60
  done
  jq -r --arg n "$name" --arg v "$version" '
    def bump($p): . == $p or startswith($p + " ");
    [.items[]? | select(.commit.message | split("\n")[0] |
       bump("\($n) \($v)") or bump("\($n): update to \($v)") or bump("Update \($n) to version \($v)"))
     | .commit.committer.date][0] // empty' <<< "$res" 2>/dev/null
}

# For a formula or cask not on GitHub: when did Homebrew package its current version?
check_homebrew_release() {
  local kind=$1 name=$2 json=$3 version repo date
  version=$(jq -r '.version // .versions.stable // empty' <<< "$json")
  version=${version%%,*}
  if [ -z "$version" ] || [ "$version" = latest ]; then
    ok "$name" unknown "not on GitHub, and Homebrew tracks no version to date"
    return
  fi
  repo=Homebrew/homebrew-core
  [ "$kind" = cask ] && repo=Homebrew/homebrew-cask
  date=$(homebrew_packaged "$repo" "$name" "$version")
  if [ -z "$date" ]; then
    warn "$name" "no commit in $repo packaging $version (a very old release, or an unusual commit title)"
    return
  fi
  report_release "$name" "$date" "$repo"
}

# Third-party tap (owner/tap/name): not in Homebrew's API, so read the formula from the tap's
# repo (owner/homebrew-tap). Use its GitHub upstream if it has one; otherwise date its last
# change in the tap, since taps only touch a formula to release it.
check_tap() {
  local name=$1 owner tap formula taprepo tree file rb repo last
  owner=${name%%/*}; tap=${name#*/}; tap=${tap%%/*}; formula=${name##*/}
  taprepo="$owner/homebrew-$tap"
  tree=$(github "repos/$taprepo/git/trees/HEAD?recursive=1")
  if ! jq -e '.tree' <<< "$tree" >/dev/null 2>&1; then
    rate_limited "$tree" && { echo "GitHub API rate limit reached. Set GITHUB_TOKEN and run again." >&2; exit 2; }
    if [ "$(jq -r '.message? // empty' <<< "$tree" 2>/dev/null)" = "Not Found" ]; then
      fail "$name" "tap repo $taprepo not found"
    else
      warn "$name" "couldn't read tap repo $taprepo from GitHub, so not checked"
    fi
    return
  fi
  file=$(jq -r --arg f "$formula.rb" '.tree[].path | select(. == $f or endswith("/" + $f))' <<< "$tree" | head -1)
  if [ -z "$file" ]; then
    fail "$name" "no $formula.rb in $taprepo (renamed or removed?)"
    return
  fi
  rb=$(curl -sfL $RETRY "https://raw.githubusercontent.com/$taprepo/HEAD/$file")
  repo=$(grep -E '^[[:space:]]*(url|homepage)[[:space:]]' <<< "$rb" | github_repo)
  if [ -n "$repo" ] && check_github "$name" "$repo"; then
    return
  fi
  last=$(github "repos/$taprepo/commits?path=$file&per_page=1" | jq -r '.[0].commit.committer.date // empty' 2>/dev/null)
  if [ -z "$last" ]; then
    ok "$name" unknown "couldn't read the history of $file in $taprepo"
    return
  fi
  report_release "$name" "$last" "$taprepo"
}

failures=0
echo "Checking upstream activity (stale = no commit in ${STALE_DAYS} days, or no release in ${RELEASE_STALE_DAYS})"
while read -r kind name; do
  if [[ "$name" == */*/* ]]; then
    check_tap "$name"
    continue
  fi

  homebrew_json "$kind" "$name"
  case $? in
    1) fail "$name" "no $kind by this name in Homebrew (renamed, removed, or an alias?)"; continue ;;
    2) warn "$name" "couldn't read Homebrew's API (HTTP $http_code), so not checked"; continue ;;
  esac
  if [ "$(jq -r '.disabled' <<< "$json")" = true ]; then
    fail "$name" "disabled in Homebrew: $(jq -r '.disable_reason // "no reason given"' <<< "$json") (since $(jq -r '.disable_date // "?"' <<< "$json"))"
    continue
  fi
  if [ "$(jq -r '.deprecated' <<< "$json")" = true ]; then
    warn "$name" "deprecated in Homebrew: $(jq -r '.deprecation_reason // "no reason given"' <<< "$json")"
  fi

  repo=$(jq -r '[.urls.stable.url?, .url?, .homepage?] | map(select(. != null)) | .[]' <<< "$json" | github_repo)
  if [ -n "$repo" ] && check_github "$name" "$repo"; then
    continue
  fi
  check_homebrew_release "$kind" "$name" "$json"
done < <(if [ $# -gt 0 ]; then packages | grep -E "[ /]($(IFS='|'; echo "$*"))\$"; else packages; fi)

echo
if (( failures )); then
  echo "$failures package(s) no longer install."
  exit 1
fi
echo "No disabled or missing packages."
