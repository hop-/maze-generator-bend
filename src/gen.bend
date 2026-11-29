import Base
import ./grid.bend as G
import ./growing_tree.bend as GT
import ./path.bend as P
import ./patch.bend as PT
import ./division.bend as DV

# Pure entry point used by main, the tests and the laws: build the grid with
# the chosen algorithm, then place the entrance and exit.
# Algorithm ids are the ones in cli.bend (0 = growing_tree).

def grid_for.n(n: Nat, +l: G.Layout, +seed: U32, +hard: U32) -> Array<U32>:
  match n:
    case 0n:
      GT.gt_region(G.new_grid(l), l, seed, hard)
    case 1n+a:
      match a:
        case 0n:
          PT.patch_grid(G.new_grid(l), l, seed, hard)
        case 1n+b:
          match b:
            case 0n:
              DV.division_grid(G.new_grid(l), l, seed)
            case 1n+c:
              GT.gt_region(G.new_grid(l), l, seed, hard)

def grid_for(+alg: U32, +l: G.Layout, +seed: U32, +hard: U32) -> Array<U32>:
  grid_for.n(U32.to_nat(U32.min(alg, 9)), l, seed, hard)

def gen(+alg: U32, +w: U32, +h: U32, +seed: U32, +hard: U32, +braid: U32) -> G.Maze:
  +l = G.layout(w, h)
  P.place(grid_for(alg, l, seed, hard), l, seed, 0)
