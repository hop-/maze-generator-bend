import Base
import ./grid.bend as G
import ./growing_tree.bend as GT
import ./path.bend as P
import ./patch.bend as PT
import ./division.bend as DV
import ./braid.bend as BR
import ./simple.bend as SM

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
              match c:
                case 0n:
                  SM.simple_grid(G.new_grid(l), l, seed, 3)
                case 1n+d:
                  match d:
                    case 0n:
                      SM.simple_grid(G.new_grid(l), l, seed, 4)
                    case 1n+e:
                      GT.gt_region(G.new_grid(l), l, seed, hard)

def grid_for(+alg: U32, +l: G.Layout, +seed: U32, +hard: U32) -> Array<U32>:
  grid_for.n(U32.to_nat(U32.min(alg, 9)), l, seed, hard)

def gen.fin(r: Array<U32> & U32, +l: G.Layout, +seed: U32) -> G.Maze:
  (g, +added) = r
  P.place(g, l, seed, added)

# The grid (algorithm + braid) and how many walls braid opened.
def build(+alg: U32, +w: U32, +h: U32, +seed: U32, +hard: U32, +braid: U32) -> Array<U32> & U32:
  +l = G.layout(w, h)
  BR.braid(grid_for(alg, l, seed, hard), l, braid, seed)

# Braid runs before placement, so the exit is still the farthest cell.
def gen(+alg: U32, +w: U32, +h: U32, +seed: U32, +hard: U32, +braid: U32) -> G.Maze:
  +l = G.layout(w, h)
  gen.fin(BR.braid(grid_for(alg, l, seed, hard), l, braid, seed), l, seed)
