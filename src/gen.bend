import Base
import ./grid.bend as G
import ./growing_tree.bend as GT
import ./path.bend as P

# Pure entry point used by main, the tests and the laws: build the grid with
# the chosen algorithm, then place the entrance and exit.
# Algorithm ids are the ones in cli.bend (0 = growing_tree).

def grid_for(+alg: U32, +l: G.Layout, +seed: U32, +hard: U32) -> Array<U32>:
  GT.gt_region(G.new_grid(l), l, seed, hard)

def gen(+alg: U32, +w: U32, +h: U32, +seed: U32, +hard: U32, +braid: U32) -> G.Maze:
  +l = G.layout(w, h)
  P.place(grid_for(alg, l, seed, hard), l, seed, 0)
