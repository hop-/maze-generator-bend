import Base
import ./src/rng.bend as R
import ./src/grid.bend as G

def show_layout(+l: G.Layout) -> String:
  "w=" ++ U32.show(G.lay_w(l)) ++ " h=" ++ U32.show(G.lay_h(l)) ++ " sb=" ++ Nat.show(G.lay_sb(l)) ++ " rb=" ++ Nat.show(G.lay_rb(l)) ++ " stride=" ++ U32.show(G.lay_stride(l))

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print(show_layout(G.layout(20, 20)))
    IO.print(show_layout(G.layout(1, 1)))
    IO.print(show_layout(G.layout(1000, 600)))
    IO.print("next(1)=" ++ U32.show(R.next(1)) ++ " mix(0)=" ++ U32.show(R.mix(0)) ++ " derive(7,3)=" ++ U32.show(R.derive(7, 3)))
