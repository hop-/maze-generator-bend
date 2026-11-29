import Base
import ./rng.bend as R
import ./grid.bend as G

# recursive_division: start with every passage open, then split the region
# with a wall that has exactly one door, and recurse into both halves.
#
# Phase 1 builds the upper part of the wall tree with parallel calls, down to
# regions of at most 4096 cells (WSub). Phase 2 rasterizes it per band of rows,
# in parallel over the array's split tree: each band opens its cells, then
# walks the tree, pruned to its rows, and clears wall bits. A WSub region is
# expanded on the fly from its seed, with the same split rule, so the result
# equals a fully built tree without holding millions of nodes in memory.
#
# Splits: the longer side is cut (random on ties), the wall sits in the middle
# half of the span (keeps the parallel calls balanced), the door is uniform
# along the wall. Hardness is not used. Each split joins two connected
# regions through one door, so the maze is perfect.

type WTree is Data:
  WSub{x0: U32, y0: U32, x1: U32, y1: U32, seed: U32}
  WSplit{hz: Bool, pos: U32, door: U32, x0: U32, y0: U32, x1: U32, y1: U32, a: WTree, b: WTree}

# The split rule, shared by both phases.

def bsel(c: Bool, a: Bool, b: Bool) -> Bool:
  match c:
    case True{}:
      a
    case False{}:
      b

# Horizontal wall (between two rows) when the region is taller than wide.
def horiz(+w: U32, +h: U32, +r: U32) -> Bool:
  bsel(U32.is_eq(w, h), U32.is_eq((r .&. 1 : U32), 1), U32.is_gt(h, w))

# Wall position in [lo+1, lo+n-1], drawn from the middle half (n >= 2).
def pick_pos(+lo: U32, +n: U32, +r: U32) -> U32:
  +c = (n - 1 : U32)
  +q = (c / 4 : U32)
  ((lo + 1 : U32) + (q + R.below(r, (c - (q * 2 : U32) : U32)) : U32) : U32)

def wall_pos(+hz: Bool, +x0: U32, +y0: U32, +x1: U32, +y1: U32, +seed: U32) -> U32:
  pick_pos(G.sel(hz, y0, x0), G.sel(hz, (y1 - y0 : U32), (x1 - x0 : U32)), R.next(seed))

def wall_door(+hz: Bool, +x0: U32, +y0: U32, +x1: U32, +y1: U32, +seed: U32) -> U32:
  (G.sel(hz, x0, y0) + R.below(R.next(R.next(seed)), G.sel(hz, (x1 - x0 : U32), (y1 - y0 : U32))) : U32)

def thin(+x0: U32, +y0: U32, +x1: U32, +y1: U32) -> Bool:
  U32.is_lt((x1 - x0 : U32), 2) || U32.is_lt((y1 - y0 : U32), 2)

# Phase 1: wall tree down to regions of <= 4096 cells.

def stop_at(+x0: U32, +y0: U32, +x1: U32, +y1: U32) -> Bool:
  thin(x0, y0, x1, y1) || U32.is_le(((x1 - x0 : U32) * (y1 - y0 : U32) : U32), 4096)

def div(+fuel: Nat, stop: Bool, +x0: U32, +y0: U32, +x1: U32, +y1: U32, +seed: U32) -> WTree:
  match fuel:
    case 0n:
      WSub{x0, y0, x1, y1, seed}
    case 1n+p:
      match stop:
        case True{}:
          WSub{x0, y0, x1, y1, seed}
        case False{}:
          +hz = horiz((x1 - x0 : U32), (y1 - y0 : U32), seed)
          +pos = wall_pos(hz, x0, y0, x1, y1, seed)
          +ax1 = G.sel(hz, x1, pos)
          +ay1 = G.sel(hz, pos, y1)
          +bx0 = G.sel(hz, x0, pos)
          +by0 = G.sel(hz, pos, y0)
          a b = div(p, stop_at(x0, y0, ax1, ay1), x0, y0, ax1, ay1, R.derive(seed, 1)) div(p, stop_at(bx0, by0, x1, y1), bx0, by0, x1, y1, R.derive(seed, 2))
          WSplit{hz, pos, wall_door(hz, x0, y0, x1, y1, seed), x0, y0, x1, y1, a, b}

# Phase 2 helpers: drawing walls into a band array whose first row is b0
# (local index ((y - b0) << sb) | x).

def in_band(+y: U32, +b0: U32, +b1: U32) -> Bool:
  U32.is_ge(y, b0) && U32.is_lt(y, b1)

def clear_unless(skip: Bool, a: Array<U32>, +i: U32, +bits: U32) -> Array<U32>:
  match skip:
    case True{}:
      a
    case False{}:
      G.and_not_at(a, i, bits)

def hclear(fuel: Nat, a: Array<U32>, +base: U32, +x: U32, +door: U32, +bit: U32) -> Array<U32>:
  match fuel:
    case 0n:
      a
    case 1n+p:
      hclear(p, clear_unless(U32.is_eq(x, door), a, (base .|. x : U32), bit), base, (x + 1 : U32), door, bit)

def hrow(inb: Bool, a: Array<U32>, +l: G.Layout, +b0: U32, +row: U32, +x0: U32, +x1: U32, +door: U32, +bit: U32) -> Array<U32>:
  match inb:
    case False{}:
      a
    case True{}:
      hclear(U32.to_nat((x1 - x0 : U32)), a, U32.shln((row - b0 : U32), G.lay_sb(l)), x0, door, bit)

# Wall between rows pos-1 and pos, over columns [x0, x1), door at x = door.
def hwall(a: Array<U32>, +l: G.Layout, +b0: U32, +b1: U32, +pos: U32, +door: U32, +x0: U32, +x1: U32) -> Array<U32>:
  a = hrow(in_band((pos - 1 : U32), b0, b1), a, l, b0, (pos - 1 : U32), x0, x1, door, 4)
  hrow(in_band(pos, b0, b1), a, l, b0, pos, x0, x1, door, 1)

def vcell(skip: Bool, a: Array<U32>, +base: U32, +pos: U32) -> Array<U32>:
  match skip:
    case True{}:
      a
    case False{}:
      a = G.and_not_at(a, (base .|. (pos - 1 : U32) : U32), 2)
      G.and_not_at(a, (base .|. pos : U32), 8)

def vclear(fuel: Nat, a: Array<U32>, +l: G.Layout, +b0: U32, +pos: U32, +y: U32, +door: U32) -> Array<U32>:
  match fuel:
    case 0n:
      a
    case 1n+p:
      vclear(p, vcell(U32.is_eq(y, door), a, U32.shln((y - b0 : U32), G.lay_sb(l)), pos), l, b0, pos, (y + 1 : U32), door)

# Wall between columns pos-1 and pos, over rows [y0, y1) clipped to the band.
def vwall(a: Array<U32>, +l: G.Layout, +b0: U32, +b1: U32, +pos: U32, +door: U32, +y0: U32, +y1: U32) -> Array<U32>:
  +ys = U32.max(y0, b0)
  +ye = U32.min(y1, b1)
  vclear(U32.to_nat(G.sel(U32.is_gt(ye, ys), (ye - ys : U32), 0)), a, l, b0, pos, ys, door)

def draw(hz: Bool, a: Array<U32>, +l: G.Layout, +b0: U32, +b1: U32, +pos: U32, +door: U32, +x0: U32, +y0: U32, +x1: U32, +y1: U32) -> Array<U32>:
  match hz:
    case True{}:
      hwall(a, l, b0, b1, pos, door, x0, x1)
    case False{}:
      vwall(a, l, b0, b1, pos, door, y0, y1)

# Can a region be skipped by this band (no wall to draw, or no shared rows)?
def skip_region(+x0: U32, +y0: U32, +x1: U32, +y1: U32, +b0: U32, +b1: U32) -> Bool:
  thin(x0, y0, x1, y1) || U32.is_le(y1, b0) || U32.is_ge(y0, b1)

# Expand a region from its seed and draw its walls that fall in the band.
def expand(+fuel: Nat, skip: Bool, a: Array<U32>, +x0: U32, +y0: U32, +x1: U32, +y1: U32, +seed: U32, +l: G.Layout, +b0: U32, +b1: U32) -> Array<U32>:
  match fuel:
    case 0n:
      a
    case 1n+p:
      match skip:
        case True{}:
          a
        case False{}:
          +hz = horiz((x1 - x0 : U32), (y1 - y0 : U32), seed)
          +pos = wall_pos(hz, x0, y0, x1, y1, seed)
          +ax1 = G.sel(hz, x1, pos)
          +ay1 = G.sel(hz, pos, y1)
          +bx0 = G.sel(hz, x0, pos)
          +by0 = G.sel(hz, pos, y0)
          a = draw(hz, a, l, b0, b1, pos, wall_door(hz, x0, y0, x1, y1, seed), x0, y0, x1, y1)
          a = expand(p, skip_region(x0, y0, ax1, ay1, b0, b1), a, x0, y0, ax1, ay1, R.derive(seed, 1), l, b0, b1)
          expand(p, skip_region(bx0, by0, x1, y1, b0, b1), a, bx0, by0, x1, y1, R.derive(seed, 2), l, b0, b1)

def meets(t: WTree, +b0: U32, +b1: U32) -> Bool:
  match t:
    case WSub{x0, +y0, x1, +y1, seed}:
      U32.is_gt(y1, b0) && U32.is_lt(y0, b1)
    case WSplit{hz, pos, door, x0, +y0, x1, +y1, a, b}:
      U32.is_gt(y1, b0) && U32.is_lt(y0, b1)

def walk(t: WTree, hit: Bool, a: Array<U32>, +l: G.Layout, +b0: U32, +b1: U32) -> Array<U32>:
  match t:
    case WSub{+x0, +y0, +x1, +y1, +seed}:
      expand(U32.to_nat(((x1 - x0 : U32) + (y1 - y0 : U32) : U32)), skip_region(x0, y0, x1, y1, b0, b1), a, x0, y0, x1, y1, seed, l, b0, b1)
    case WSplit{hz, +pos, +door, +x0, +y0, +x1, +y1, +ta, +tb}:
      match hit:
        case False{}:
          a
        case True{}:
          a = draw(hz, a, l, b0, b1, pos, door, x0, y0, x1, y1)
          a = walk(ta, meets(ta, b0, b1), a, l, b0, b1)
          walk(tb, meets(tb, b0, b1), a, l, b0, b1)

# Open every in-bounds passage of the band's real cells (x, y advance
# without division; y is the global row).
def open_all(fuel: Nat, a: Array<U32>, +l: G.Layout, +b0: U32, +x: U32, +y: U32) -> Array<U32>:
  match fuel:
    case 0n:
      a
    case 1n+p:
      +w = G.lay_w(l)
      +bits = (((G.b2u(U32.is_ne(y, 0), 1) .|. G.b2u(U32.is_lt((x + 1 : U32), w), 2) : U32) .|. G.b2u(U32.is_lt((y + 1 : U32), G.lay_h(l)), 4) : U32) .|. G.b2u(U32.is_ne(x, 0), 8) : U32)
      +wrap = U32.is_eq((x + 1 : U32), w)
      open_all(p, Array.set(U32, a, (U32.shln((y - b0 : U32), G.lay_sb(l)) .|. x : U32), bits), l, b0, G.sel(wrap, 0, (x + 1 : U32)), G.sel(wrap, (y + 1 : U32), y))

def raster(pad: Bool, a: Array<U32>, +l: G.Layout, +y0: U32, +d: Nat, +t: WTree) -> Array<U32>:
  match pad:
    case True{}:
      a
    case False{}:
      +y1 = U32.min((y0 + U32.shln(1, d) : U32), G.lay_h(l))
      a = open_all(U32.to_nat(((y1 - y0 : U32) * G.lay_w(l) : U32)), a, l, y0, 0, y0)
      walk(t, meets(t, y0, y1), a, l, y0, y1)

def is_leaf(+d: Nat, +l: G.Layout, +y0: U32) -> Bool:
  U32.is_ge(y0, G.lay_h(l)) || Nat.is_le(Nat.add(d, G.lay_sb(l)), 12n)

# Parallel over bands of rows, as in patch.bend (no seams: walls come from
# the shared tree).
def bands(+d: Nat, leafy: Bool, a: Array<U32>, +l: G.Layout, +y0: U32, +t: WTree) -> Array<U32>:
  match d:
    case 0n:
      raster(U32.is_ge(y0, G.lay_h(l)), a, l, y0, 0n, t)
    case 1n+p:
      match leafy:
        case True{}:
          raster(U32.is_ge(y0, G.lay_h(l)), a, l, y0, 1n+p, t)
        case False{}:
          match a:
            case ALeaf{v}:
              ALeaf{v}
            case ANode{xs, ys}:
              +y1 = (y0 + U32.shln(1, p) : U32)
              top bot = bands(p, is_leaf(p, l, y0), xs, l, y0, t) bands(p, is_leaf(p, l, y1), ys, l, y1, t)
              ANode{top, bot}

def division_grid(a: Array<U32>, +l: G.Layout, +seed: U32) -> Array<U32>:
  +w = G.lay_w(l)
  +h = G.lay_h(l)
  +t = div(U32.to_nat((w + h : U32)), stop_at(0, 0, w, h), 0, 0, w, h, R.derive(seed, 3359))
  bands(G.lay_rb(l), is_leaf(G.lay_rb(l), l, 0), a, l, 0, t)
