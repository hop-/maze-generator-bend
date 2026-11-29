import Base
import ./rng.bend as R
import ./grid.bend as G

# Growing tree over one rectangular region (the whole maze, or one patch
# band). The region's Layout gives its real size; the array is the region's
# own (sub)array, all zeros on entry.
#
# Each step picks a branch head: with probability hard/256 the newest one
# (depth-first, long corridors), otherwise a random one (Prim-like, bushy).
# It carves to a random unvisited neighbour and pushes it, or retires the
# head when it has none. Every step adds a cell or retires a head, so the
# loop needs at most 2 * cells steps: that is its termination fuel.

type St is Type:
  St{g: Array<U32>, st: Array<U32>, len: U32, r: U32, hard: U32, l: G.Layout}

# Unvisited-neighbour mask: bit (1 << d) set when direction d is in bounds
# and its cell is not yet visited.

def avail.fin(r: Array<U32> & U32, +bit: U32) -> Array<U32> & U32:
  (g, +v) = r
  (g, G.b2u(U32.is_zero((v .&. 16 : U32)), bit))

def avail(has: Bool, g: Array<U32>, +ni: U32, +bit: U32) -> Array<U32> & U32:
  match has:
    case False{}:
      (g, 0)
    case True{}:
      avail.fin(Array.get(U32, g, ni), bit)

def mask.fin(r: Array<U32> & U32, +m: U32) -> Array<U32> & U32:
  (g, +m2) = r
  (g, (m .|. m2 : U32))

def mask.w(r: Array<U32> & U32, +l: G.Layout, +c: U32, +m: U32) -> Array<U32> & U32:
  (g, +m2) = r
  mask.fin(avail(G.has_dir(l, c, 3), g, G.step(l, c, 3), 8), (m .|. m2 : U32))

def mask.s(r: Array<U32> & U32, +l: G.Layout, +c: U32, +m: U32) -> Array<U32> & U32:
  (g, +m2) = r
  mask.w(avail(G.has_dir(l, c, 2), g, G.step(l, c, 2), 4), l, c, (m .|. m2 : U32))

def mask.e(r: Array<U32> & U32, +l: G.Layout, +c: U32) -> Array<U32> & U32:
  (g, +m) = r
  mask.s(avail(G.has_dir(l, c, 1), g, G.step(l, c, 1), 2), l, c, m)

def mask(g: Array<U32>, +l: G.Layout, +c: U32) -> Array<U32> & U32:
  mask.e(avail(G.has_dir(l, c, 0), g, G.step(l, c, 0), 1), l, c)

# A random set bit of a non-empty 4-bit mask, as a direction 0..3: rotate the
# mask by a random start and take the lowest set bit.
def pick_dir(+m: U32, +r: U32) -> U32:
  +start = (r .&. 3 : U32)
  +rot = (U32.shrn((m .|. (m << 4n) : U32), U32.to_nat(start)) .&. 15 : U32)
  ((U32.from_nat(U32.ctz(rot)) + start : U32) .&. 3 : U32)

def carve(g: Array<U32>, st: Array<U32>, +c: U32, +d: U32, +len: U32, +r: U32, +hard: U32, +l: G.Layout) -> St:
  +nc = G.step(l, c, d)
  g = G.or_at(g, c, G.dbit(d))
  g = G.or_at(g, nc, (G.dbit(G.dopp(d)) .|. 16 : U32))
  st = Array.set(U32, st, len, nc)
  St{g, st, (len + 1 : U32), r, hard, l}

def retire.fin(rs: Array<U32> & U32, +idx: U32, g: Array<U32>, +len: U32, +r: U32, +hard: U32, +l: G.Layout) -> St:
  (st, +last) = rs
  St{g, Array.set(U32, st, idx, last), (len - 1 : U32), r, hard, l}

def step.d(dead: Bool, g: Array<U32>, st: Array<U32>, +idx: U32, +c: U32, +m: U32, +len: U32, +r: U32, +hard: U32, +l: G.Layout) -> St:
  match dead:
    case True{}:
      retire.fin(Array.get(U32, st, (len - 1 : U32)), idx, g, len, r, hard, l)
    case False{}:
      carve(g, st, c, pick_dir(m, r), len, R.next(r), hard, l)

def step.c(gm: Array<U32> & U32, st: Array<U32>, +idx: U32, +c: U32, +len: U32, +r: U32, +hard: U32, +l: G.Layout) -> St:
  (g, +m) = gm
  step.d(U32.is_zero(m), g, st, idx, c, m, len, r, hard, l)

def step.b(rs: Array<U32> & U32, +idx: U32, g: Array<U32>, +len: U32, +r: U32, +hard: U32, +l: G.Layout) -> St:
  (st, +c) = rs
  step.c(mask(g, l, c), st, idx, c, len, r, hard, l)

# Zig's getBranchHeadIndex: newest head, or a random one.
def pick_head(newest: Bool, +len: U32, +r: U32) -> U32:
  match newest:
    case True{}:
      (len - 1 : U32)
    case False{}:
      R.below(r, len)

def step.go(+idx: U32, g: Array<U32>, st: Array<U32>, +len: U32, +r: U32, +hard: U32, +l: G.Layout) -> St:
  step.b(Array.get(U32, st, idx), idx, g, len, r, hard, l)

def step.a(empty: Bool, g: Array<U32>, st: Array<U32>, +len: U32, +r: U32, +hard: U32, +l: G.Layout) -> St:
  match empty:
    case True{}:
      St{g, st, len, r, hard, l}
    case False{}:
      +r1 = R.next(r)
      +r2 = R.next(r1)
      step.go(pick_head(U32.is_lt((r1 .&. 255 : U32), hard), len, r2), g, st, len, R.next(r2), hard, l)

def step(s: St) -> St:
  match s:
    case St{g, st, +len, +r, +hard, +l}:
      step.a(U32.is_zero(len), g, st, len, r, hard, l)

def run(fuel: Nat, s: St) -> St:
  match fuel:
    case 0n:
      s
    case 1n+p:
      run(p, step(s))

def st_grid(s: St) -> Array<U32>:
  match s:
    case St{g, st, len, r, hard, l}:
      g

def start(a: Array<U32>, +l: G.Layout, +r0: U32, +hard: U32, +c0: U32) -> Array<U32>:
  st = Array.set(U32, G.new_grid(l), 0, c0)
  st_grid(run(U32.to_nat((G.lay_cells(l) * 2 : U32)), St{G.or_at(a, c0, 16), st, 1, R.next(r0), hard, l}))

# Generate a perfect maze over region `l` in array `a` (all zeros on entry).
def gt_region(a: Array<U32>, +l: G.Layout, +seed: U32, +hard: U32) -> Array<U32>:
  +r0 = R.derive(seed, 1)
  start(a, l, r0, hard, G.cell_index(l, R.below(r0, G.lay_cells(l))))
