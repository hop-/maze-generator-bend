import Base
import ./rng.bend as R
import ./grid.bend as G

# binary_tree and sidewinder: row-local algorithms, generated in parallel
# over bands of rows (the array split tree, as in patch.bend). A band only
# writes its own cells; everything it needs from neighbouring rows is
# recomputed from the same seeds, so no band touches another band's cells.
# Both produce perfect mazes with a strong bias (an open top row, and for
# binary_tree an open right column).

# binary_tree: every cell carves north or east at random; the top row can
# only carve east, the right column only north, the top-right cell nothing.
# Decision: 0 none, 1 north, 2 east.
def bt_dec(+l: G.Layout, +s: U32, +x: U32, +y: U32) -> U32:
  +top = U32.is_eq(y, 0)
  +right = U32.is_eq((x + 1 : U32), G.lay_w(l))
  +coin = U32.is_eq((U32.shrn(R.derive(s, G.index(l, x, y)), 16n) .&. 1 : U32), 1)
  G.sel(top && right, 0, G.sel(top, 2, G.sel(right, 1, G.sel(coin, 1, 2))))

def bt_bits(+l: G.Layout, +s: U32, +x: U32, +y: U32) -> U32:
  +own = bt_dec(l, s, x, y)
  +n = G.b2u(U32.is_eq(own, 1), 1)
  +e = G.b2u(U32.is_eq(own, 2), 2)
  +so = G.b2u(U32.is_lt((y + 1 : U32), G.lay_h(l)) && U32.is_eq(bt_dec(l, s, x, (y + 1 : U32)), 1), 4)
  +we = G.b2u(U32.is_ne(x, 0) && U32.is_eq(bt_dec(l, s, (x - 1 : U32), y), 2), 8)
  (((n .|. e : U32) .|. so : U32) .|. we : U32)

def bt_band(fuel: Nat, a: Array<U32>, +l: G.Layout, +s: U32, +b0: U32, +x: U32, +y: U32) -> Array<U32>:
  match fuel:
    case 0n:
      a
    case 1n+p:
      +wrap = U32.is_eq((x + 1 : U32), G.lay_w(l))
      bt_band(p, Array.set(U32, a, (U32.shln((y - b0 : U32), G.lay_sb(l)) .|. x : U32), bt_bits(l, s, x, y)), l, s, b0, G.sel(wrap, 0, (x + 1 : U32)), G.sel(wrap, (y + 1 : U32), y))

# sidewinder: each row extends a run eastward and, when it closes the run at
# random (or at the right edge), carves north from one random cell of the run.
# Row 0 is one corridor. `full` writes the row's own cells; with full = False
# only the south bits of the row above are written (used for the first row
# below a band). The random stream per row is the same in both modes.

type SW is Type:
  SW{a: Array<U32>, run: U32, r: U32}

def or_if(c: Bool, a: Array<U32>, +i: U32, +v: U32) -> Array<U32>:
  match c:
    case True{}:
      G.or_at(a, i, v)
    case False{}:
      a

def sw_north(go: Bool, a: Array<U32>, +l: G.Layout, +b0: U32, +y: U32, +k: U32, +full: Bool) -> Array<U32>:
  match go:
    case False{}:
      a
    case True{}:
      a = or_if(full, a, (U32.shln((y - b0 : U32), G.lay_sb(l)) .|. k : U32), 1)
      or_if(U32.is_gt(y, b0), a, (U32.shln(((y - 1 : U32) - b0 : U32), G.lay_sb(l)) .|. k : U32), 4)

def sw_row(fuel: Nat, s: SW, +l: G.Layout, +b0: U32, +y: U32, +x: U32, +full: Bool) -> SW:
  match fuel:
    case 0n:
      s
    case 1n+p:
      match s:
        case SW{a, +run, +r}:
          +r1 = R.next(r)
          +r2 = R.next(r1)
          +last = U32.is_eq((x + 1 : U32), G.lay_w(l))
          +close = last || (U32.is_ne(y, 0) && U32.is_eq((U32.shrn(r1, 16n) .&. 1 : U32), 1))
          +i = (U32.shln((y - b0 : U32), G.lay_sb(l)) .|. x : U32)
          a = or_if(full && Bool.not(close), a, i, 2)
          a = or_if(full && Bool.not(close), a, (i + 1 : U32), 8)
          +k = (run + R.below(r2, ((x - run : U32) + 1 : U32)) : U32)
          a = sw_north(close && U32.is_ne(y, 0), a, l, b0, y, k, full)
          sw_row(p, SW{a, G.sel(close, (x + 1 : U32), run), R.next(r2)}, l, b0, y, (x + 1 : U32), full)

def sw_arr(s: SW) -> Array<U32>:
  match s:
    case SW{a, run, r}:
      a

def sw_one(a: Array<U32>, +l: G.Layout, +s: U32, +b0: U32, +y: U32, +full: Bool) -> Array<U32>:
  sw_arr(sw_row(U32.to_nat(G.lay_w(l)), SW{a, 0, R.derive(s, y)}, l, b0, y, 0, full))

def sw_rows(fuel: Nat, a: Array<U32>, +l: G.Layout, +s: U32, +b0: U32, +y: U32) -> Array<U32>:
  match fuel:
    case 0n:
      a
    case 1n+p:
      sw_rows(p, sw_one(a, l, s, b0, y, True{}), l, s, b0, (y + 1 : U32))

def sw_below(more: Bool, a: Array<U32>, +l: G.Layout, +s: U32, +b0: U32, +b1: U32) -> Array<U32>:
  match more:
    case False{}:
      a
    case True{}:
      sw_one(a, l, s, b0, b1, False{})

def sw_band(a: Array<U32>, +l: G.Layout, +s: U32, +b0: U32, +b1: U32) -> Array<U32>:
  a = sw_rows(U32.to_nat((b1 - b0 : U32)), a, l, s, b0, b0)
  sw_below(U32.is_lt(b1, G.lay_h(l)), a, l, s, b0, b1)

# Band recursion shared by both (alg: 3 sidewinder, 4 binary_tree).

def leaf.alg(sidewinder: Bool, a: Array<U32>, +l: G.Layout, +y0: U32, +y1: U32, +s: U32) -> Array<U32>:
  match sidewinder:
    case True{}:
      sw_band(a, l, s, y0, y1)
    case False{}:
      bt_band(U32.to_nat(((y1 - y0 : U32) * G.lay_w(l) : U32)), a, l, s, y0, 0, y0)

def leaf.go(pad: Bool, a: Array<U32>, +l: G.Layout, +y0: U32, +d: Nat, +s: U32, +alg: U32) -> Array<U32>:
  match pad:
    case True{}:
      a
    case False{}:
      +y1 = U32.min((y0 + U32.shln(1, d) : U32), G.lay_h(l))
      leaf.alg(U32.is_eq(alg, 3), a, l, y0, y1, s)

def is_leaf(+d: Nat, +l: G.Layout, +y0: U32) -> Bool:
  U32.is_ge(y0, G.lay_h(l)) || Nat.is_le(Nat.add(d, G.lay_sb(l)), 12n)

def bands(+d: Nat, leafy: Bool, a: Array<U32>, +l: G.Layout, +y0: U32, +s: U32, +alg: U32) -> Array<U32>:
  match d:
    case 0n:
      leaf.go(U32.is_ge(y0, G.lay_h(l)), a, l, y0, 0n, s, alg)
    case 1n+p:
      match leafy:
        case True{}:
          leaf.go(U32.is_ge(y0, G.lay_h(l)), a, l, y0, 1n+p, s, alg)
        case False{}:
          match a:
            case ALeaf{v}:
              ALeaf{v}
            case ANode{xs, ys}:
              +y1 = (y0 + U32.shln(1, p) : U32)
              top bot = bands(p, is_leaf(p, l, y0), xs, l, y0, s, alg) bands(p, is_leaf(p, l, y1), ys, l, y1, s, alg)
              ANode{top, bot}

def simple_grid(a: Array<U32>, +l: G.Layout, +seed: U32, +alg: U32) -> Array<U32>:
  bands(G.lay_rb(l), is_leaf(G.lay_rb(l), l, 0), a, l, 0, R.derive(seed, (alg + 4660 : U32)), alg)
