import Base
import ../src/grid.bend as G
import ../src/gen.bend as GEN
import ../src/validate.bend as V

# Compiled test matrix: every algorithm x sizes x seeds x braid must
# validate, then validator self-tests check that corrupted mazes are
# rejected with the right message. Exits 1 on any failure.

def NALG() -> U32:
  5

def ss(b: Bool, x: String, y: String) -> String:
  match b:
    case True{}:
      x
    case False{}:
      y

def alg_name(+a: U32) -> String:
  ss(U32.is_eq(a, 0), "growing_tree", ss(U32.is_eq(a, 1), "patch_growing_tree", ss(U32.is_eq(a, 2), "recursive_division", ss(U32.is_eq(a, 3), "sidewinder", "binary_tree"))))

# Sizes: 1x1 1x7 7x1 2x2 3x5 20x20 50x37 64x64 256x256 1000x600.
def size_w(+i: U32) -> U32:
  G.sel(U32.is_eq(i, 0), 1, G.sel(U32.is_eq(i, 1), 1, G.sel(U32.is_eq(i, 2), 7, G.sel(U32.is_eq(i, 3), 2, G.sel(U32.is_eq(i, 4), 3, G.sel(U32.is_eq(i, 5), 20, G.sel(U32.is_eq(i, 6), 50, G.sel(U32.is_eq(i, 7), 64, G.sel(U32.is_eq(i, 8), 256, 1000)))))))))

def size_h(+i: U32) -> U32:
  G.sel(U32.is_eq(i, 0), 1, G.sel(U32.is_eq(i, 1), 7, G.sel(U32.is_eq(i, 2), 1, G.sel(U32.is_eq(i, 3), 2, G.sel(U32.is_eq(i, 4), 5, G.sel(U32.is_eq(i, 5), 20, G.sel(U32.is_eq(i, 6), 37, G.sel(U32.is_eq(i, 7), 64, G.sel(U32.is_eq(i, 8), 256, 600)))))))))

# Per algorithm: 10 sizes x 3 seeds x 2 braid values.
def PER_ALG() -> U32:
  60

def join(xs: List<String>) -> String:
  match xs:
    case Nil{}:
      ""
    case Con{h, t}:
      "; " ++ h ++ join(t)

def verdict.go(xs: List<String>, +label: String) -> String & Bool:
  match xs:
    case Nil{}:
      ("ok   " ++ label, True{})
    case Con{h, t}:
      ("FAIL " ++ label ++ "; " ++ h ++ join(t), False{})

def verdict(r: G.Maze & List<String>, +label: String) -> String & Bool:
  (m, xs) = r
  verdict.go(xs, label)

def matrix_case(+k: U32) -> String & Bool:
  +alg = (k / PER_ALG() : U32)
  +rem = (k % PER_ALG() : U32)
  +si = (rem / 6 : U32)
  +r2 = (rem % 6 : U32)
  +seed = ((r2 / 2 : U32) + 1 : U32)
  +braid = ((r2 % 2 : U32) * 5 : U32)
  +w = size_w(si)
  +h = size_h(si)
  +label = alg_name(alg) ++ " " ++ U32.show(w) ++ "x" ++ U32.show(h) ++ " s=" ++ U32.show(seed) ++ " b=" ++ U32.show(braid)
  verdict(V.validate(GEN.gen(alg, w, h, seed, 100, braid)), label)

# Validator self-tests on a 6x6 growing-tree maze.

def has_prefix(xs: List<String>, +p: String) -> Bool:
  match xs:
    case Nil{}:
      False{}
    case Con{+h, t}:
      String.starts_with(h, p) || has_prefix(t, p)

def expect.go(ok: Bool, +label: String, +p: String) -> String & Bool:
  match ok:
    case True{}:
      ("ok   self-test " ++ label ++ " rejected (" ++ p ++ ")", True{})
    case False{}:
      ("FAIL self-test " ++ label ++ " not rejected with " ++ p, False{})

def expect(r: G.Maze & List<String>, +p: String, +label: String) -> String & Bool:
  (m, xs) = r
  expect.go(has_prefix(xs, p), label, p)

def xor_at.fin(r: Array<U32> & U32, +i: U32, +v: U32) -> Array<U32>:
  (a, +old) = r
  Array.set(U32, a, i, (old .^. v : U32))

def xor_at(a: Array<U32>, +i: U32, +v: U32) -> Array<U32>:
  xor_at.fin(Array.get(U32, a, i), i, v)

# kind: 0 one-sided passage, 1 border opening, 2 isolated cell (0,0),
# 3 braided maze claimed perfect (handled on the braid field).
def corrupt.n(n: Nat, g: Array<U32>, +stride: U32) -> Array<U32>:
  match n:
    case 0n:
      xor_at(g, 0, 2)
    case 1n+a:
      match a:
        case 0n:
          G.or_at(g, 0, 1)
        case 1n+b:
          match b:
            case 0n:
              G.and_not_at(G.and_not_at(G.and_not_at(g, 0, 15), 1, 8), stride, 1)
            case 1n+c:
              g

def corrupt(+kind: U32, m: G.Maze) -> G.Maze:
  match m:
    case G.Maze{g, +l, +s, +f, +b}:
      G.Maze{corrupt.n(U32.to_nat(kind), g, G.lay_stride(l)), l, s, f, G.sel(U32.is_eq(kind, 3), 0, b)}

def self_case(+j: U32) -> String & Bool:
  +p = ss(U32.is_eq(j, 0), "symmetry", ss(U32.is_eq(j, 1), "border", ss(U32.is_eq(j, 2), "reach", "edges")))
  +label = ss(U32.is_eq(j, 0), "one-sided passage", ss(U32.is_eq(j, 1), "border opening", ss(U32.is_eq(j, 2), "isolated cell", "braided maze claimed perfect")))
  expect(V.validate(corrupt(j, GEN.gen(0, 6, 6, 1, 100, G.sel(U32.is_eq(j, 3), 1, 0)))), p, label)

def case.go(in_matrix: Bool, +k: U32, +m: U32) -> String & Bool:
  match in_matrix:
    case True{}:
      matrix_case(k)
    case False{}:
      self_case((k - m : U32))

def run_case(+k: U32) -> String & Bool:
  +m = (NALG() * PER_ALG() : U32)
  case.go(U32.is_lt(k, m), k, m)

def exit_if(bad: Bool) -> IO(Unit):
  match bad:
    case True{}:
      IO.exit(1)
    case False{}:
      IO.pure(Unit, Unit{})

# prev is the result of case k-1; print it, then run case k.

def finish(+fails: U32, +total: U32) -> IO(Unit):
  do IO<Unit>:
    IO.print(U32.show((total - fails : U32)) ++ "/" ++ U32.show(total) ++ " passed")
    exit_if(U32.is_ne(fails, 0))

def loop(fuel: Nat, prev: String & Bool, +k: U32, +fails: U32, +total: U32) -> IO(Unit):
  match fuel:
    case 0n:
      (line, ok) = prev
      +f2 = (fails + G.b2u(Bool.not(ok), 1) : U32)
      do IO<Unit>:
        IO.print(line)
        finish(f2, total)
    case 1n+p:
      (line, ok) = prev
      do IO<Unit>:
        IO.print(line)
        loop(p, run_case(k), (k + 1 : U32), (fails + G.b2u(Bool.not(ok), 1) : U32), total)

def main() -> IO(Unit):
  +total = ((NALG() * PER_ALG() : U32) + 4 : U32)
  loop(U32.to_nat((total - 1 : U32)), run_case(0), 1, 0, total)
