import Base
import ./grid.bend as G

# ASCII output, the same as the Zig writer: 2H+1 lines of 2W+1 two-char
# tokens. "[]" wall, "  " path, ">M" entrance, "M>" exit (exit wins when both
# are the same cell). Each maze row renders as two lines: the cells with their
# east walls, then the south walls below them.

def tok(open: Bool) -> String:
  match open:
    case True{}:
      "  "
    case False{}:
      "[]"

def ctok.s(is_start: Bool) -> String:
  match is_start:
    case True{}:
      ">M"
    case False{}:
      "  "

def ctok.f(is_finish: Bool, +i: U32, +start: U32) -> String:
  match is_finish:
    case True{}:
      "M>"
    case False{}:
      ctok.s(U32.is_eq(i, start))

def ctok(+i: U32, +start: U32, +finish: U32) -> String:
  ctok.f(U32.is_eq(i, finish), i, start)

def east(+v: U32) -> String:
  tok(U32.is_ne((v .&. 2 : U32), 0))

def south(+v: U32) -> String:
  tok(U32.is_ne((v .&. 4 : U32), 0))

# r holds cell (base + x), already read. Lines are built right to left, so
# each step prepends and never copies the tail.
def row(fuel: Nat, r: Array<U32> & U32, +base: U32, +x: U32, +start: U32, +finish: U32, c: String, w: String) -> Array<U32> & (String & String):
  match fuel:
    case 0n:
      (g, +v) = r
      (g, ("[]" ++ ctok((base + x : U32), start, finish) ++ east(v) ++ c ++ "\n", "[]" ++ south(v) ++ "[]" ++ w ++ "\n"))
    case 1n+p:
      (g, +v) = r
      row(p, Array.get(U32, g, (base + x - 1 : U32)), base, (x - 1 : U32), start, finish, ctok((base + x : U32), start, finish) ++ east(v) ++ c, south(v) ++ "[]" ++ w)

# The two output lines of maze row y.
def row_lines(g: Array<U32>, +l: G.Layout, +y: U32, +start: U32, +finish: U32) -> Array<U32> & (String & String):
  +last = (G.lay_w(l) - 1 : U32)
  row(U32.to_nat(last), Array.get(U32, g, G.index(l, last, y)), G.index(l, 0, y), last, start, finish, "", "")

def border(n: Nat, acc: String) -> String:
  match n:
    case 0n:
      acc
    case 1n+p:
      border(p, "[]" ++ acc)

# The top border line.
def top(+l: G.Layout) -> String:
  border(U32.to_nat(((G.lay_w(l) * 2 : U32) + 1 : U32)), "\n")
