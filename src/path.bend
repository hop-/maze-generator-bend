import Base
import ./rng.bend as R
import ./grid.bend as G

# Breadth-first search over open passages from a start cell. Distances are
# stored +1 (0 = unseen, start = 1). Each cell is enqueued at most once, so
# `cells` pops is the termination fuel. Passages pointing out of bounds are
# ignored, so a corrupted grid cannot make the search read padding.

# Working state of the neighbour visits within one pop.
type V is Type:
  V{dist: Array<U32>, q: Array<U32>, tail: U32, far: U32, maxd: U32}

type B is Type:
  B{g: Array<U32>, dist: Array<U32>, q: Array<U32>, head: U32, tail: U32, far: U32, maxd: U32, l: G.Layout}

# Result: the grid back, the distance array, the farthest cell, its distance,
# and how many cells were reached.
type BfsOut is Type:
  BfsOut{g: Array<U32>, dist: Array<U32>, far: U32, maxd: U32, reached: U32}

def visit.set(fresh: Bool, dist: Array<U32>, q: Array<U32>, +tail: U32, +far: U32, +maxd: U32, +nc: U32, +nd: U32) -> V:
  match fresh:
    case False{}:
      V{dist, q, tail, far, maxd}
    case True{}:
      +better = U32.is_gt(nd, maxd)
      V{Array.set(U32, dist, nc, nd), Array.set(U32, q, tail, nc), (tail + 1 : U32), G.sel(better, nc, far), G.sel(better, nd, maxd)}

def visit.chk(rd: Array<U32> & U32, q: Array<U32>, +tail: U32, +far: U32, +maxd: U32, +nc: U32, +nd: U32) -> V:
  (dist, +old) = rd
  visit.set(U32.is_zero(old), dist, q, tail, far, maxd, nc, nd)

def visit(open: Bool, v: V, +nc: U32, +nd: U32) -> V:
  match open:
    case False{}:
      v
    case True{}:
      match v:
        case V{dist, q, +tail, +far, +maxd}:
          visit.chk(Array.get(U32, dist, nc), q, tail, far, maxd, nc, nd)

def is_open(+v: U32, +l: G.Layout, +c: U32, +d: U32) -> Bool:
  U32.is_ne((v .&. G.dbit(d) : U32), 0) && G.has_dir(l, c, d)

def bstep.fin(v: V, g: Array<U32>, +head: U32, +l: G.Layout) -> B:
  match v:
    case V{dist, q, tail, far, maxd}:
      B{g, dist, q, head, tail, far, maxd, l}

def bstep.c(rg: Array<U32> & U32, rd: Array<U32> & U32, q: Array<U32>, +c: U32, +head: U32, +tail: U32, +far: U32, +maxd: U32, +l: G.Layout) -> B:
  (g, +v) = rg
  (dist, +d) = rd
  +nd = (d + 1 : U32)
  v0 = {V{dist, q, tail, far, maxd} : V}
  v1 = visit(is_open(v, l, c, 0), v0, G.step(l, c, 0), nd)
  v2 = visit(is_open(v, l, c, 1), v1, G.step(l, c, 1), nd)
  v3 = visit(is_open(v, l, c, 2), v2, G.step(l, c, 2), nd)
  v4 = visit(is_open(v, l, c, 3), v3, G.step(l, c, 3), nd)
  bstep.fin(v4, g, (head + 1 : U32), l)

def bstep.b(rq: Array<U32> & U32, g: Array<U32>, dist: Array<U32>, +head: U32, +tail: U32, +far: U32, +maxd: U32, +l: G.Layout) -> B:
  (q, +c) = rq
  bstep.c(Array.get(U32, g, c), Array.get(U32, dist, c), q, c, head, tail, far, maxd, l)

def bstep.a(go: Bool, g: Array<U32>, dist: Array<U32>, q: Array<U32>, +head: U32, +tail: U32, +far: U32, +maxd: U32, +l: G.Layout) -> B:
  match go:
    case False{}:
      B{g, dist, q, head, tail, far, maxd, l}
    case True{}:
      bstep.b(Array.get(U32, q, head), g, dist, head, tail, far, maxd, l)

def bstep(s: B) -> B:
  match s:
    case B{g, dist, q, +head, +tail, +far, +maxd, +l}:
      bstep.a(U32.is_lt(head, tail), g, dist, q, head, tail, far, maxd, l)

def brun(fuel: Nat, s: B) -> B:
  match fuel:
    case 0n:
      s
    case 1n+p:
      brun(p, bstep(s))

def bfs.out(s: B) -> BfsOut:
  match s:
    case B{g, dist, q, head, tail, far, maxd, l}:
      BfsOut{g, dist, far, maxd, tail}

def bfs(g: Array<U32>, +l: G.Layout, +start: U32) -> BfsOut:
  dist = Array.set(U32, G.new_grid(l), start, 1)
  q = Array.set(U32, G.new_grid(l), 0, start)
  bfs.out(brun(U32.to_nat(G.lay_cells(l)), B{g, dist, q, 0, 1, start, 1, l}))

# Entrance: a random real cell, from its own seed stream.
def pick_start(+l: G.Layout, +seed: U32) -> U32:
  G.cell_index(l, R.below(R.derive(seed, 48879), G.lay_cells(l)))

def place.fin(o: BfsOut, +l: G.Layout, +start: U32, +braid: U32) -> G.Maze:
  match o:
    case BfsOut{g, dist, far, maxd, reached}:
      G.Maze{g, l, start, far, braid}

# Entrance at a random cell, exit at the cell farthest from it.
def place(g: Array<U32>, +l: G.Layout, +seed: U32, +braid: U32) -> G.Maze:
  +start = pick_start(l, seed)
  place.fin(bfs(g, l, start), l, start, braid)
