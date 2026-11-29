import Base
import ./grid.bend as G
import ./path.bend as P

# Runtime validator. Checks, for the real cells of a generated maze:
#   border    no passage opens to the outside
#   symmetry  every passage is open on both sides
#   edges     passages = cells - 1 + braid (a spanning tree plus extra loops)
#   reach     BFS from the entrance reaches every cell
#   exit      the exit is at maximum BFS distance; both ends are in bounds
# It returns one message per failed check (empty list = valid).

# Border and symmetry scan state: grid, border faults, one-sided passages.
type VS is Type:
  VS{g: Array<U32>, bb: U32, bs: U32}

def vchk.fin(rn: Array<U32> & U32, +want: U32, +bb: U32, +bs: U32) -> VS:
  (g, +nv) = rn
  VS{g, bb, (bs + G.b2u(U32.is_zero((nv .&. want : U32)), 1) : U32)}

def vchk(on: Bool, inb: Bool, g: Array<U32>, +ni: U32, +want: U32, +bb: U32, +bs: U32) -> VS:
  match on:
    case False{}:
      VS{g, bb, bs}
    case True{}:
      match inb:
        case False{}:
          VS{g, (bb + 1 : U32), bs}
        case True{}:
          vchk.fin(Array.get(U32, g, ni), want, bb, bs)

def vcell.d(vs: VS, +v: U32, +l: G.Layout, +i: U32, +d: U32) -> VS:
  match vs:
    case VS{g, +bb, +bs}:
      vchk(U32.is_ne((v .&. G.dbit(d) : U32), 0), G.has_dir(l, i, d), g, G.step(l, i, d), G.dbit(G.dopp(d)), bb, bs)

def vcell(rg: Array<U32> & U32, +bb: U32, +bs: U32, +l: G.Layout, +i: U32) -> VS:
  (g, +v) = rg
  vcell.d(vcell.d(vcell.d(vcell.d(VS{g, bb, bs}, v, l, i, 0), v, l, i, 1), v, l, i, 2), v, l, i, 3)

# Scan the real cells row by row; (x, y) advance without division.
def vloop(fuel: Nat, vs: VS, +l: G.Layout, +x: U32, +y: U32) -> VS:
  match fuel:
    case 0n:
      vs
    case 1n+p:
      match vs:
        case VS{g, +bb, +bs}:
          +i = G.index(l, x, y)
          +wrap = U32.is_eq((x + 1 : U32), G.lay_w(l))
          vloop(p, vcell(Array.get(U32, g, i), bb, bs, l, i), l, G.sel(wrap, 0, (x + 1 : U32)), G.sel(wrap, (y + 1 : U32), y))

# Sum of passage bits over the whole array (padding cells are 0).
def count.node(a: Array<U32> & U32, b: Array<U32> & U32) -> Array<U32> & U32:
  (xs, +e1) = a
  (ys, +e2) = b
  (ANode{xs, ys}, (e1 + e2 : U32))

def count(a: Array<U32>) -> Array<U32> & U32:
  match a:
    case ALeaf{+v}:
      (ALeaf{v}, U32.from_nat(U32.popcount((v .&. 15 : U32))))
    case ANode{xs, ys}:
      l r = count(xs) count(ys)
      count.node(l, r)

def in_bounds(+l: G.Layout, +i: U32) -> Bool:
  U32.is_lt(G.x_of(l, i), G.lay_w(l)) && U32.is_lt(G.y_of(l, i), G.lay_h(l))

def fail_if(bad: Bool, msg: String, rest: List<String>) -> List<String>:
  match bad:
    case True{}:
      msg <> rest
    case False{}:
      rest

def report(+bb: U32, +bs: U32, +e: U32, +l: G.Layout, +braid: U32, +reached: U32, +fd: U32, +maxd: U32, +start: U32, +finish: U32) -> List<String>:
  +want = ((G.lay_cells(l) - 1 : U32) + braid : U32)
  +ok_ends = in_bounds(l, start) && in_bounds(l, finish)
  r0 = fail_if(Bool.not(ok_ends), "bounds: entrance or exit outside the maze", [])
  r1 = fail_if(U32.is_ne(fd, maxd), "exit: exit distance " ++ U32.show(fd) ++ " but farthest is " ++ U32.show(maxd), r0)
  r2 = fail_if(U32.is_ne(reached, G.lay_cells(l)), "reach: " ++ U32.show(reached) ++ " of " ++ U32.show(G.lay_cells(l)) ++ " cells reachable", r1)
  r3 = fail_if(U32.is_ne(e, want), "edges: " ++ U32.show(e) ++ " passages, expected " ++ U32.show(want), r2)
  r4 = fail_if(U32.is_ne(bs, 0), "symmetry: " ++ U32.show(bs) ++ " one-sided passage(s)", r3)
  fail_if(U32.is_ne(bb, 0), "border: " ++ U32.show(bb) ++ " passage(s) open to the outside", r4)

def fin(rd: Array<U32> & U32, g: Array<U32>, +bb: U32, +bs: U32, +e: U32, +l: G.Layout, +start: U32, +finish: U32, +braid: U32, +maxd: U32, +reached: U32) -> G.Maze & List<String>:
  (dist, +fd) = rd
  (G.Maze{g, l, start, finish, braid}, report(bb, bs, e, l, braid, reached, fd, maxd, start, finish))

def after_bfs(o: P.BfsOut, +bb: U32, +bs: U32, +e: U32, +l: G.Layout, +start: U32, +finish: U32, +braid: U32) -> G.Maze & List<String>:
  match o:
    case P.BfsOut{g, dist, far, +maxd, +reached}:
      fin(Array.get(U32, dist, finish), g, bb, bs, e, l, start, finish, braid, maxd, reached)

def after_count(rc: Array<U32> & U32, +bb: U32, +bs: U32, +l: G.Layout, +start: U32, +finish: U32, +braid: U32) -> G.Maze & List<String>:
  (g, +sum) = rc
  after_bfs(P.bfs(g, l, start), bb, bs, (sum / 2 : U32), l, start, finish, braid)

def after_scan(vs: VS, +l: G.Layout, +start: U32, +finish: U32, +braid: U32) -> G.Maze & List<String>:
  match vs:
    case VS{g, +bb, +bs}:
      after_count(count(g), bb, bs, l, start, finish, braid)

# Validate a maze; hands the maze back next to the list of failures.
def validate(m: G.Maze) -> G.Maze & List<String>:
  match m:
    case G.Maze{g, +l, +start, +finish, +braid}:
      after_scan(vloop(U32.to_nat(G.lay_cells(l)), VS{g, 0, 0}, l, 0, 0), l, start, finish, braid)

def is_empty(xs: List<String>) -> Bool:
  match xs:
    case Nil{}:
      True{}
    case Con{h, t}:
      False{}

def validate_ok.fin(r: G.Maze & List<String>) -> Bool:
  (m, xs) = r
  is_empty(xs)

def validate_ok(m: G.Maze) -> Bool:
  validate_ok.fin(validate(m))
