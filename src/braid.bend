import Base
import ./rng.bend as R
import ./grid.bend as G

# --braid N: open up to N extra interior walls at random, which adds loops.
# At most 8 attempts per requested opening; an attempt that hits the border
# or an already-open wall does not count. Returns the grid and how many walls
# were actually opened, which the validator adds to the expected edge count.

type Br is Type:
  Br{g: Array<U32>, added: U32, r: U32}

def try.go(open: Bool, g: Array<U32>, +c: U32, +d: U32, +l: G.Layout, +added: U32, +r: U32) -> Br:
  match open:
    case False{}:
      Br{g, added, r}
    case True{}:
      g = G.or_at(g, c, G.dbit(d))
      Br{G.or_at(g, G.step(l, c, d), G.dbit(G.dopp(d))), (added + 1 : U32), r}

def try.chk(rg: Array<U32> & U32, +c: U32, +d: U32, +l: G.Layout, +added: U32, +r: U32) -> Br:
  (g, +v) = rg
  try.go(U32.is_zero((v .&. G.dbit(d) : U32)) && G.has_dir(l, c, d), g, c, d, l, added, r)

def bstep.a(more: Bool, g: Array<U32>, +added: U32, +r: U32, +l: G.Layout) -> Br:
  match more:
    case False{}:
      Br{g, added, r}
    case True{}:
      +r1 = R.next(r)
      +r2 = R.next(r1)
      +c = G.cell_index(l, R.below(r1, G.lay_cells(l)))
      try.chk(Array.get(U32, g, c), c, (r2 .&. 3 : U32), l, added, r2)

def bstep(s: Br, +l: G.Layout, +n: U32) -> Br:
  match s:
    case Br{g, +added, +r}:
      bstep.a(U32.is_lt(added, n), g, added, r, l)

def brun(fuel: Nat, s: Br, +l: G.Layout, +n: U32) -> Br:
  match fuel:
    case 0n:
      s
    case 1n+p:
      brun(p, bstep(s, l, n), l, n)

def out(s: Br) -> Array<U32> & U32:
  match s:
    case Br{g, added, r}:
      (g, added)

def braid(g: Array<U32>, +l: G.Layout, +n: U32, +seed: U32) -> Array<U32> & U32:
  +want = U32.min(n, (G.lay_cells(l) * 2 : U32))
  out(brun(U32.to_nat((want * 8 : U32)), Br{g, 0, R.derive(seed, 739869)}, l, want))
