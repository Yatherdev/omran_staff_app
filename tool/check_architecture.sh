#!/usr/bin/env bash
# Fails when the presentation layer talks to the database, or holds a raw colour
# or a raw font size.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

# The presentation layer, plus the old top-level widget folder while it exists.
targets="lib/presentation"
if [ -d lib/widgets ]; then
  targets="$targets lib/widgets"
fi

fail=0
scan() {
  local pattern="$1" label="$2" hits
  hits=$(grep -rn --include='*.dart' -E "$pattern" $targets || true)
  if [ -n "$hits" ]; then
    echo "FAIL: $label"
    echo "$hits" | sed 's/^/  /'
    fail=1
  fi
}
scan "Supabase\.instance" "Supabase.instance inside presentation"
scan "\.from\('" "a table query inside presentation"
scan "\.rpc\('" "an RPC inside presentation"
scan "Color\(0x" "a raw colour inside presentation"
scan "fontSize: *[0-9]" "a raw font size inside presentation"
if [ "$fail" -eq 0 ]; then
  echo "OK: $targets hold no database access, no raw colour, no raw font size."
fi
exit "$fail"
