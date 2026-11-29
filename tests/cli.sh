#!/bin/sh
# CLI checks for maze_generator_bend: determinism across thread counts,
# same-seed repeatability, output size, and exit codes for bad input.
# Usage: tests/cli.sh [path/to/maze_generator_bend]

set -u

BIN=${1:-build/maze_generator_bend}
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT INT TERM

fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; fails=$((fails + 1)); }

hash_of() { sha256sum "$1" | cut -d' ' -f1; }

# Same output for 1 and 8 threads.
for alg in growing_tree patch_growing_tree recursive_division sidewinder binary_tree; do
  "$BIN" -a "$alg" -W 300 -H 300 -s 7 -o "$TMP/t1.txt" +RTS --threads 1 -RTS >/dev/null
  "$BIN" -a "$alg" -W 300 -H 300 -s 7 -o "$TMP/t8.txt" +RTS --threads 8 -RTS >/dev/null
  if [ "$(hash_of "$TMP/t1.txt")" = "$(hash_of "$TMP/t8.txt")" ]; then
    pass "$alg: same output with 1 and 8 threads"
  else
    fail "$alg: output differs between 1 and 8 threads"
  fi
done

# Same seed twice gives the same file.
"$BIN" -a patch_growing_tree -W 64 -H 40 -s 11 --braid 3 -o "$TMP/a.txt" >/dev/null
"$BIN" -a patch_growing_tree -W 64 -H 40 -s 11 --braid 3 -o "$TMP/b.txt" >/dev/null
if cmp -s "$TMP/a.txt" "$TMP/b.txt"; then
  pass "same seed twice gives identical output"
else
  fail "same seed twice gives different output"
fi

# File size is (2H+1)(4W+3).
for size in "1 1" "7 3" "50 37"; do
  set -- $size
  "$BIN" -W "$1" -H "$2" -s 1 -o "$TMP/s.txt" >/dev/null
  want=$(( (2 * $2 + 1) * (4 * $1 + 3) ))
  got=$(wc -c < "$TMP/s.txt" | tr -d ' ')
  if [ "$got" -eq "$want" ]; then
    pass "${1}x${2}: file size $got"
  else
    fail "${1}x${2}: file size $got, expected $want"
  fi
done

# Bad input exits 1.
expect_exit_1() {
  if "$BIN" "$@" -o "$TMP/x.txt" >/dev/null 2>&1; then
    fail "exit 1 expected for: $*"
  else
    pass "exit 1 for: $*"
  fi
}
expect_exit_1 -W 0
expect_exit_1 -a nope
expect_exit_1 -W abc
expect_exit_1 -W 5000 -H 5000
expect_exit_1 -W 4294967316
expect_exit_1 -l 300
expect_exit_1 --bogus

if [ "$fails" -eq 0 ]; then
  echo "cli checks: all passed"
else
  echo "cli checks: $fails failed"
  exit 1
fi
