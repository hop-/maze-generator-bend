import Base

# The maze grid is one Array<U32> in padded row-major order:
#   index(x, y) = y * 2^sb + x, with 2^sb >= w (stride) and 2^rb >= h (rows).
# Every array subtree above depth rb is therefore a band of whole rows, which
# is what the parallel algorithms split on. Padding cells (x >= w or y >= h)
# are never touched and stay 0.
#
# Cell bits: N=1 E=2 S=4 W=8 (open passage), VISITED=16 (generation scratch).
# Directions as numbers: 0=N 1=E 2=S 3=W, so bit = 1 << d, opposite = (d+2)&3.

type Layout is Data:
  Layout{w: U32, h: U32, sb: Nat, rb: Nat}

# Smallest k with 2^k >= n (0 for n <= 1).
def clog.go(fuel: Nat, done: Bool, +k: Nat, +n: U32) -> Nat:
  match fuel:
    case 0n:
      k
    case 1n+p:
      match done:
        case True{}:
          k
        case False{}:
          clog.go(p, U32.is_ge(U32.shln(1, 1n+k), n), 1n+k, n)

def ceil_log2(+n: U32) -> Nat:
  clog.go(32n, U32.is_ge(1, n), 0n, n)

def layout(+w: U32, +h: U32) -> Layout:
  Layout{w, h, ceil_log2(w), ceil_log2(h)}

def lay_w(l: Layout) -> U32:
  match l:
    case Layout{w, h, sb, rb}:
      w

def lay_h(l: Layout) -> U32:
  match l:
    case Layout{w, h, sb, rb}:
      h

def lay_sb(l: Layout) -> Nat:
  match l:
    case Layout{w, h, sb, rb}:
      sb

def lay_rb(l: Layout) -> Nat:
  match l:
    case Layout{w, h, sb, rb}:
      rb

# Array depth: the array holds 2^(sb+rb) cells.
def lay_depth(l: Layout) -> Nat:
  match l:
    case Layout{w, h, sb, rb}:
      Nat.add(sb, rb)

def lay_stride(l: Layout) -> U32:
  U32.shln(1, lay_sb(l))

# Number of real cells, w * h.
def lay_cells(l: Layout) -> U32:
  match l:
    case Layout{w, h, sb, rb}:
      (w * h : U32)

def index(+l: Layout, +x: U32, +y: U32) -> U32:
  (U32.shln(y, lay_sb(l)) .|. x : U32)

def x_of(+l: Layout, +i: U32) -> U32:
  (i .&. (lay_stride(l) - 1 : U32) : U32)

def y_of(+l: Layout, +i: U32) -> U32:
  U32.shrn(i, lay_sb(l))

# Real cell number k in [0, w*h) to its array index.
def cell_index(+l: Layout, +k: U32) -> U32:
  index(l, U32.mod(k, lay_w(l)), U32.div(k, lay_w(l)))

def new_grid(+l: Layout) -> Array<U32>:
  Array.new(U32, lay_depth(l), 0)

# Numeric directions.

def dbit(+d: U32) -> U32:
  U32.shln(1, U32.to_nat(d))

def dopp(+d: U32) -> U32:
  ((d + 2 : U32) .&. 3 : U32)

def has_dir.n(d: Nat, +l: Layout, +x: U32, +y: U32) -> Bool:
  match d:
    case 0n:
      U32.is_ne(y, 0)
    case 1n+q:
      match q:
        case 0n:
          U32.is_lt((x + 1 : U32), lay_w(l))
        case 1n+q2:
          match q2:
            case 0n:
              U32.is_lt((y + 1 : U32), lay_h(l))
            case 1n+q3:
              U32.is_ne(x, 0)

# Does real cell i have an in-bounds neighbour in direction d?
def has_dir(+l: Layout, +i: U32, +d: U32) -> Bool:
  has_dir.n(U32.to_nat(d), l, x_of(l, i), y_of(l, i))

def step.n(d: Nat, +l: Layout, +i: U32) -> U32:
  match d:
    case 0n:
      (i - lay_stride(l) : U32)
    case 1n+q:
      match q:
        case 0n:
          (i + 1 : U32)
        case 1n+q2:
          match q2:
            case 0n:
              (i + lay_stride(l) : U32)
            case 1n+q3:
              (i - 1 : U32)

# Index of the neighbour of i in direction d (only meaningful if has_dir).
def step(+l: Layout, +i: U32, +d: U32) -> U32:
  step.n(U32.to_nat(d), l, i)

# Directions as data, for laws and readability.

type Dir is Data:
  N{}
  E{}
  S{}
  W{}

def opposite(d: Dir) -> Dir:
  match d:
    case N{}:
      S{}
    case E{}:
      W{}
    case S{}:
      N{}
    case W{}:
      E{}

def bit(d: Dir) -> U32:
  match d:
    case N{}:
      1
    case E{}:
      2
    case S{}:
      4
    case W{}:
      8

# Opposite of a single passage bit: N<->S, E<->W.
def opp_bit(+b: U32) -> U32:
  (((b << 2n) .|. (b >> 2n)) .&. 15 : U32)

# Array helpers. A read hands the array back next to the value, and Bend
# cannot destructure a call's result in place, so each read-modify-write is a
# helper that receives the (array, value) pair as a parameter.

def or_at.fin(r: Array<U32> & U32, +i: U32, +v: U32) -> Array<U32>:
  (a, +old) = r
  Array.set(U32, a, i, (old .|. v : U32))

def or_at(a: Array<U32>, +i: U32, +v: U32) -> Array<U32>:
  or_at.fin(Array.get(U32, a, i), i, v)

def and_not_at.fin(r: Array<U32> & U32, +i: U32, +v: U32) -> Array<U32>:
  (a, +old) = r
  Array.set(U32, a, i, (old .&. U32.not(v) : U32))

def and_not_at(a: Array<U32>, +i: U32, +v: U32) -> Array<U32>:
  and_not_at.fin(Array.get(U32, a, i), i, v)

def b2u(b: Bool, +v: U32) -> U32:
  match b:
    case True{}:
      v
    case False{}:
      0

def sel(b: Bool, +x: U32, +y: U32) -> U32:
  match b:
    case True{}:
      x
    case False{}:
      y

# A generated maze: grid, layout, entrance and exit indices, and the number of
# extra passages --braid added (0 for a perfect maze).
type Maze is Type:
  Maze{g: Array<U32>, l: Layout, start: U32, finish: U32, braid: U32}
