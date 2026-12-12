#!/usr/bin/env bash
#
# next-version.sh:  print the next release version, YYYY.MM.N (calendar versioning)
#
# YYYY.MM is this month in UTC (month zero-padded, so tags sort in order) and N counts that
# month's releases from 0: 2026.12.0, 2026.12.1, then 2027.01.0. Reads the existing tags,
# so run it in a checkout that has them (actions/checkout with fetch-depth: 0).
#
# Environment variables:
#   - RELEASE_MONTH: YYYY.MM to use instead of this month (for testing)
#

set -euo pipefail

month="${RELEASE_MONTH:-$(date -u +%Y.%m)}"
if ! [[ "$month" =~ ^[0-9]{4}\.(0[1-9]|1[0-2])$ ]]; then
  echo "Not a YYYY.MM month: $month" >&2
  exit 1
fi

last=$(git tag --list "$month.*" | sed "s/^$month\.//" | grep -E '^[0-9]+$' | sort -n | tail -1 || true)
if [ -z "$last" ]; then
  echo "$month.0"
else
  echo "$month.$((last + 1))"
fi
