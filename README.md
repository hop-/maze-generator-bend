# Maze Generator (Bend)

A maze generator written in [Bend 2](https://github.com/bendlang/bend), ported from the Zig
[maze-generator](https://github.com/hop-/maze-generator). The point of the port is to test Bend 2
on a familiar app: its fork-join parallelism, its affine arrays, and its laws-and-proofs system.
The [Findings](#findings) section records what that showed.

## Requirements

- Bend **2.0.40** (`curl -fsSL https://bend-lang.com/install.sh | sh`, installs to `~/.bend`)
- clang 14 or later (native builds)
- For `make verdict` only: Lean v4.34.0 through [elan](https://github.com/leanprover/elan)
  (`elan toolchain install leanprover/lean4:v4.34.0`); the Makefile adds `~/.elan/bin` to `PATH`
- For `make bench` only: Zig and a checkout of the Zig maze-generator (`ZIG_MG_DIR`, default
  `../maze-generator`)

Bend checks bend-lang.com for updates once a day; the Makefile and `bench.sh` set
`BEND_NO_TELEMETRY=1`. Set it in your shell to turn the check off everywhere.

## Build and test

```bash
make build      # build/maze_generator_bend and build/run_tests
make check      # type, termination and affinity checks
make test       # 304-case test matrix + CLI checks (about 6 s)
make proofs     # LAWS.bend proven by PROOF.bend (about 40 s)
make verdict    # the same proofs rechecked by Bend's Lean-proven kernel (about 70 s, needs Lean)
make bench      # Bend vs Zig timing table in bench/results.md
```

## Usage

```bash
maze_generator_bend [option [value]] [+RTS --threads N -RTS]
```

| Option | Default | Meaning |
| --- | --- | --- |
| `-W`, `--width <n>` | 20 | Maze width in cells |
| `-H`, `--height <n>` | 20 | Maze height in cells |
| `-s`, `--seed <n>` | random | Seed, 0–4294967295 (U32) |
| `-l`, `--level`, `--hardness <n>` | 100 | 0–255: chance (n/256) that the growing tree extends its newest branch. Low gives bushy mazes, high gives long corridors. Used by the two growing-tree algorithms only |
| `-a`, `--algorithm <name>` | `growing_tree` | `growing_tree`, `patch_growing_tree`, `recursive_division`, `sidewinder`, `binary_tree` |
| `-o`, `--output <path>` | `maze.txt` | Output file |
| `--braid <n>` | 0 | Open up to n extra walls, which adds loops |
| `--validate` | off | Check the maze; print `valid` or each failure, and exit 1 if invalid |
| `-h`, `--help` | | Show help |

Threads are a Bend runtime option, not a flag: `+RTS --threads 4 -RTS`. The output is the same
for any thread count. Mazes may have at most 2^24 cells after padding each side to a power of two
(for example 4096×4096). Bad input prints an error and exits 1.

```bash
maze_generator_bend -W 50 -H 30 -s 12345
maze_generator_bend -a patch_growing_tree -W 4096 -H 4096 -o big.txt +RTS --threads 4 -RTS
maze_generator_bend -a recursive_division --braid 20 --validate
```

The program prints the size, hardness, seed, algorithm, thread count, and three timings:
grid generation, entrance/exit placement (BFS) and output.

### Output format

The output is the same as the Zig tool's: `2H+1` lines of `2W+1` two-character tokens, so the file
is `(2H+1)·(4W+3)` bytes.

- `[]` wall
- `  ` path
- `>M` entrance, at a random cell
- `M>` exit, at the cell farthest from the entrance

## Algorithms

All five produce **perfect mazes**: exactly one path between any two cells. `--braid` adds
loops on request.

- **`growing_tree`** (sequential): the Zig algorithm. Keep a list of branch heads. Pick the
  newest one (with chance `hardness/256`) or a random one, carve to a random unvisited neighbour,
  and retire heads that have none.
- **`patch_growing_tree`** (parallel): the grid is one array in padded row-major order, so the
  array's own binary tree splits it into bands of whole rows. The generator recurses on that tree
  with Bend's parallel call (`t b = patch(top) patch(bottom)`), grows a tree in each band of about
  4096 cells, and joins every pair of bands with **exactly one** door. Two spanning trees plus one
  edge make a spanning tree. (The Zig version cuts several openings per seam, so it has loops.)
- **`recursive_division`** (parallel): open everything, then split each region with a wall
  that has one door, and recurse into both halves. The upper levels of the wall tree are built
  with parallel calls. The grid is then rasterized per band of rows, in parallel. Small regions
  are expanded on the fly from their seeds, so the full tree never has to be held in memory.
- **`sidewinder`** and **`binary_tree`** (parallel over row bands): classic row-local algorithms
  with a strong bias (an open top corridor; binary tree also opens the right column). A band
  writes only its own cells. Binary tree computes each cell's bits from its own and its
  neighbours' seeded decisions. Sidewinder carves its rows sequentially, then replays the first
  row below the band to get the south walls of its last row.

Random choices come from xorshift32 streams derived from the seed per band, region and step,
never from scheduling. That is why the output doesn't depend on the thread count.

## Validation

There are three layers, from cheapest to strongest:

1. **Runtime validator** (`--validate`, `src/validate.bend`): passages are symmetric; the border
   is closed; passages = cells − 1 + braid; every cell is reachable from the entrance; and the
   exit is at maximum distance.
2. **Test matrix** (`make test`, `tests/run.bend`): every algorithm × 10 sizes (1×1 up to
   1000×600) × 3 seeds × braid {0, 5} must validate. Self-tests check that the validator rejects
   corrupted mazes. `tests/cli.sh` checks thread-count determinism, repeatability, file sizes and
   exit codes.
3. **Laws** (`make proofs`, `LAWS.bend` / `PROOF.bend`), checked by Bend's prover:
   - `opposite` is an involution, and the passage bits of opposite directions match (case split);
   - the PRNG gives its known outputs;
   - on a model of the patch merge tree (`src/model.bend`), **cells = 1 + passages**, by
     induction with one Nat lemma;
   - each algorithm produces a valid 6×6 maze for two seeds. The checker runs the generator and
     the validator itself.

   `make verdict` rechecks all of them with Bend's kernel, which has a Lean proof of soundness:
   ALL PROOFS CHECK.

**What is proven:** the direction algebra, the PRNG values, the spanning-tree edge count of the
merge model, and six concrete 6×6 mazes. **What is only checked at runtime:** that the compiled
generators produce connected, perfect mazes at every size. A connectivity proof would be a project
of its own in a prover without tactics.

## Benchmark

`make bench` on an i7-1165G7 (4 cores, 8 threads), Bend 2.0.40 vs Zig 0.17.1 ReleaseFast, seed 1.
Times are in ms; "wall" includes writing the maze file. Full table: [bench/results.md](bench/results.md).

| 4096×4096 | Bend gen 1t | Bend gen 4t | Speedup | Bend place | Bend output | Bend wall (4t) | Zig wall (4t) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| growing_tree | 710 | 710 | 1.0× | 381 | 4712 | 5806 | 2034 |
| patch_growing_tree | 582 | 293 | 2.0× | 71 | 4764 | 5131 | 1248 |
| recursive_division | 973 | 397 | 2.5× | 366 | 4742 | 5509 | n/a |
| sidewinder | 415 | 245 | 1.7× | 288 | 4587 | 5124 | n/a |
| binary_tree | 299 | 222 | 1.3× | 302 | 4740 | 5267 | n/a |

At 1024×1024, Bend's generation plus placement takes 30–60 ms, and output about 260 ms. Zig's
whole run takes 75–120 ms. Binary tree scales least (1.3× at 4 threads). It does little work per cell (three seed hashes),
so the likely limit is memory and scheduling overhead, but that wasn't measured.

## Findings

What porting a familiar app to Bend 2.0.40 showed.

### What worked well

- **Safe parallelism with no locks.** Matching an array's `ANode{top, bottom}` and calling
  `t b = f(top) f(bottom)` gives two parallel calls that each own half of the grid. The affine type
  system guarantees they can't race, and the result is deterministic.
  - `recursive_division` speeds up 2.5× on 4 cores, `patch_growing_tree` 2.0× and `sidewinder`
    1.7×. A synthetic
    benchmark in the feasibility spike reached 5.8× at 8 threads.
  - Speedup stops at 4 threads on this machine (4 physical cores). Bend's fork-join scheduler
    needs balanced calls, so the padding bands of non-power-of-two heights cost some balance.
- **In-place arrays in a pure language.** `a[i] <- v` rewrites in place. Sequential generation
  is fast: the growing tree covers 1M cells in about 35 ms.
- **The prover as a test runner.** A law over a concrete computation is proved by `{==}`, so
  "this 6×6 maze is valid" is checked by running the generator inside the checker. A false
  claim fails with expected/observed values.
- **Small proofs are practical without tactics.** The merge-model induction and its Nat lemma
  checked on the first attempt, using `%e : P` rewrites.
- **Mandatory termination documents complexity.** Every loop counts down a fuel bound with a
  reason: 2·cells steps for the growing tree, cells pops for BFS, W+H depth for division.
- **Fast native compiles.** Under a second for the whole program, to one C file, through clang.

### What hurt

- **No destructuring or matching of a computed value.** `(a, v) = Array.get(a, i)` is
  rejected, and so is matching a call's result. Every array read in the middle of a function
  becomes a helper that takes the `(array, value)` pair as a parameter. The growing tree needs
  about 15 such helpers.
- **Other language restrictions:**
  - no mutual recursion, and defs must come before use;
  - no `if` (pass a `Bool` to a helper that matches it);
  - a `let` can't come before a match on a parameter;
  - no destructuring inside `do` blocks;
  - constructors used as values need type annotations.

  The port is about 2,060 lines of Bend (five algorithms, validator, laws and tests) against
  977 lines of Zig (two algorithms).
- **Affine values everywhere.** An affine `List` can't be measured and then consumed (the
  argument parser uses a fixed bound of 1024 steps instead). Anything reused needs `+`.
- **Numbers are Nat, U32 and F32 only.**
  - Seeds shrink from u64 to U32, so the same seed doesn't give the same maze as Zig.
  - `U32.read` wraps silently on overflow, so the CLI parses with `Nat.read` and a range check.
  - Array indexes wrap silently instead of failing, which makes the validator essential.
- **Strings are linked lists of characters.** Writing the ASCII maze takes about 4.7 s of the 5.1 s
  wall time at 4096², while Zig's whole run is 1.2–2.0 s. The spike's simpler renderer was about
  100 ms faster at 1024²; the cause wasn't found (follow-up).
- **Laws over concrete data are slow and size-limited.**
  - Each 8×8 maze law takes 4–7 s in `bend`'s checker, and a 32×32 one about 90 s (spike).
  - The proven kernel behind `--verdict` has a fixed normalization budget
    (`FUEL := 400000000` in `bendtt.lean`). An 8×8 maze law ran out of fuel ("a mismatch between
    the TypeScript implementation and the formalized BendTT kernel", as Bend reports). 6×6 is
    the largest size checked that passes (about 13 s each), so the concrete laws use 6×6.
  - `--verdict` also needs a Lean v4.34.0 toolchain to build the kernel.
- **A young toolchain:** terse errors, no debugger, no test framework, and the effect ABI changes
  with every release.

## Project structure

```none
maze-generator-bend/
├── main.bend              # IO shell: args, seed, timing, validate, row-by-row file output
├── src/
│   ├── rng.bend           # xorshift32, mix, derive, below
│   ├── grid.bend          # Layout, cell bits, directions, array helpers, Maze
│   ├── growing_tree.bend  # region growing tree
│   ├── patch.bend         # patch_growing_tree (parallel bands + seam doors)
│   ├── division.bend      # recursive_division (parallel wall tree + band raster)
│   ├── simple.bend        # sidewinder and binary_tree (parallel bands)
│   ├── braid.bend         # --braid
│   ├── path.bend          # BFS, entrance and exit
│   ├── validate.bend      # runtime validator
│   ├── render.bend        # ASCII rows
│   ├── cli.bend           # argument parsing and help
│   ├── gen.bend           # pure entry point: gen(alg, w, h, seed, hardness, braid)
│   └── model.bend         # merge-tree model for the laws
├── tests/run.bend         # compiled test matrix and validator self-tests
├── tests/cli.sh           # CLI checks
├── LAWS.bend, PROOF.bend  # laws and their proofs
├── bench.sh               # benchmark against the Zig version
└── Makefile
```

## License

MIT, see [LICENSE](LICENSE).
