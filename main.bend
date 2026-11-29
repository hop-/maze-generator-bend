import Base
import ./src/rng.bend as R
import ./src/grid.bend as G
import ./src/growing_tree.bend as GT
import ./src/path.bend as P
import ./src/validate.bend as V

# temporary driver for task 03: validator on good and corrupted mazes

def join(xs: List<String>) -> String:
  match xs:
    case Nil{}:
      "valid"
    case Con{h, t}:
      h ++ "; " ++ join(t)

def res(r: G.Maze & List<String>) -> String:
  (m, xs) = r
  join(xs)

def gen(+w: U32, +h: U32, +seed: U32) -> G.Maze:
  +l = G.layout(w, h)
  P.place(GT.gt_region(G.new_grid(l), l, seed, 100), l, seed, 0)

def open_border(m: G.Maze) -> G.Maze:
  match m:
    case G.Maze{g, +l, +s, +f, +b}:
      G.Maze{G.or_at(g, 0, 1), l, s, f, b}

def claim_braid(m: G.Maze) -> G.Maze:
  match m:
    case G.Maze{g, +l, +s, +f, +b}:
      G.Maze{g, l, s, f, 1}

def cut_east(m: G.Maze) -> G.Maze:
  match m:
    case G.Maze{g, +l, +s, +f, +b}:
      G.Maze{G.and_not_at(G.and_not_at(g, 0, 2), 1, 8), l, s, f, b}

def flipE.fin(r: Array<U32> & U32) -> Array<U32>:
  (g, +v) = r
  Array.set(U32, g, 0, (v .^. 2 : U32))

def try(+w: U32, +h: U32, +seed: U32) -> String:
  U32.show(w) ++ "x" ++ U32.show(h) ++ " s=" ++ U32.show(seed) ++ ": " ++ res(V.validate(gen(w, h, seed)))

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print(try(1, 1, 1))
    IO.print(try(1, 7, 2))
    IO.print(try(7, 1, 3))
    IO.print(try(3, 5, 4))
    IO.print(try(20, 20, 5))
    IO.print(try(1000, 600, 6))
    IO.print("flip-one-side E: " ++ res(V.validate(G.Maze{flipE.fin(Array.get(U32, GT.gt_region(G.new_grid(G.layout(4, 4)), G.layout(4, 4), 9, 100), 0)), G.layout(4, 4), 0, 0, 0})))
    IO.print("border N open:  " ++ res(V.validate(open_border(gen(4, 4, 9)))))
    IO.print("cut 0-1 passage: " ++ res(V.validate(cut_east(gen(4, 1, 9)))))
    IO.print("braid claimed:  " ++ res(V.validate(claim_braid(gen(4, 4, 9)))))
