import Base
import ./src/rng.bend as R
import ./src/grid.bend as G
import ./src/growing_tree.bend as GT

# temporary driver for task 02: edge and visited counts

def count.add(a: U32 & U32, b: U32 & U32) -> U32 & U32:
  (+e1, +v1) = a
  (+e2, +v2) = b
  ((e1 + e2 : U32), (v1 + v2 : U32))

def count(a: Array<U32>) -> U32 & U32:
  match a:
    case ALeaf{+v}:
      (U32.from_nat(U32.popcount((v .&. 15 : U32))), U32.shrn((v .&. 16 : U32), 4n))
    case ANode{xs, ys}:
      count.add(count(xs), count(ys))

def report(+w: U32, +h: U32, c: U32 & U32) -> String:
  (+e, +v) = c
  U32.show(w) ++ "x" ++ U32.show(h) ++ ": edges=" ++ U32.show((e / 2 : U32)) ++ " visited=" ++ U32.show(v) ++ " cells-1=" ++ U32.show(((w * h : U32) - 1 : U32))

def try(+w: U32, +h: U32, +hard: U32) -> String:
  +l = G.layout(w, h)
  report(w, h, count(GT.gt_region(G.new_grid(l), l, 42, hard)))

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print(try(1, 1, 100))
    IO.print(try(1, 7, 100))
    IO.print(try(7, 1, 100))
    IO.print(try(3, 5, 0))
    IO.print(try(20, 20, 255))
    IO.print(try(1000, 600, 100))
