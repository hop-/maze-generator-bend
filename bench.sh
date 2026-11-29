#!/bin/sh
# Benchmark maze_generator_bend against the Zig maze-generator (ReleaseFast).
#
# Builds both, runs every algorithm at 1024x1024 and 4096x4096 with 1, 2, 4
# and 8 threads, and writes a markdown table to bench/results.md.
# The Zig project is only read: it is compiled into build/zig/.
#
# Usage: ./bench.sh            (ZIG_MG_DIR defaults to ../maze-generator)

set -eu

BEND=${BEND:-$HOME/.bend/bin/bend}
ZIG_MG_DIR=${ZIG_MG_DIR:-../maze-generator}
export BEND_NO_TELEMETRY=1

BIN=build/maze_generator_bend
ZBIN=build/zig/maze_generator
OUT=bench/results.md
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT INT TERM

mkdir -p build/zig bench
"$BEND" main.bend -o "$BIN"
zig build-exe "$ZIG_MG_DIR/src/main.zig" -O ReleaseFast \
  --cache-dir build/zig/cache -femit-bin="$ZBIN"

now_ms() { echo $(( $(date +%s%N) / 1000000 )); }

# field NAME FILE: the "N ms" value of a "NAME: N ms" line.
field() { sed -n "s/^$1: \([0-9]*\) ms$/\1/p" "$2"; }

{
  echo "# Benchmark results"
  echo
  echo "Machine: $(nproc) CPUs, $(uname -sr). $("$BEND" version 2>/dev/null | head -1), Zig $(zig version) (ReleaseFast)."
  echo "Seed 1, hardness 100, one run per row; times in ms. \"Wall\" includes writing the maze file."
  echo "Bend columns come from the program's own timers: grid generation, BFS exit placement, output."
  echo "Zig's growing_tree runs on one thread whatever -t says; Zig has only growing_tree and patch_growing_tree."
  echo
  echo "| Size | Algorithm | Threads | Bend wall | Bend gen | Bend place | Bend output | Zig wall |"
  echo "| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |"
} > "$OUT"

for size in 1024 4096; do
  for alg in growing_tree patch_growing_tree recursive_division sidewinder binary_tree; do
    for t in 1 2 4 8; do
      s=$(now_ms)
      "$BIN" -a "$alg" -W "$size" -H "$size" -s 1 -o "$TMP/b.txt" \
        +RTS --threads "$t" -RTS > "$TMP/b.log"
      bw=$(( $(now_ms) - s ))
      gen=$(field Generation "$TMP/b.log")
      place=$(field Placement "$TMP/b.log")
      outp=$(field Output "$TMP/b.log")
      zw="n/a"
      if [ "$alg" = growing_tree ] || [ "$alg" = patch_growing_tree ]; then
        s=$(now_ms)
        "$ZBIN" -a "$alg" -W "$size" -H "$size" -s 1 -t "$t" -o "$TMP/z.txt" > /dev/null
        zw=$(( $(now_ms) - s ))
      fi
      row="| ${size}x${size} | $alg | $t | $bw | $gen | $place | $outp | $zw |"
      echo "$row"
      echo "$row" >> "$OUT"
    done
  done
done

echo
echo "Wrote $OUT"
