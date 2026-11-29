import Base
import ./rng.bend as R
import ./grid.bend as G
import ./growing_tree.bend as GT

# patch_growing_tree: split the grid into bands of whole rows by recursing on
# the array's own binary tree, generate every band in parallel with the
# growing tree, and join each pair of bands with exactly one door.
#
# With the padded row-major layout, the subtree that covers 2^d rows starting
# at row y0 is an Array of depth sb + d whose local index is
# (y - y0) << sb | x, so a band is generated in place by gt_region with its
# own Layout. Two spanning trees plus one door are a spanning tree, so the
# result is a perfect maze. All seeds come from derive(seed, ...), never from
# scheduling, so the output is the same for any thread count.

# Stop splitting at about 4096 padded cells (at least one row), or when the
# band is all padding.
def is_leaf(+d: Nat, +l: G.Layout, +y0: U32) -> Bool:
  U32.is_ge(y0, G.lay_h(l)) || Nat.is_le(Nat.add(d, G.lay_sb(l)), 12n)

def leaf.go(pad: Bool, a: Array<U32>, +l: G.Layout, +y0: U32, +d: Nat, +seed: U32, +hard: U32) -> Array<U32>:
  match pad:
    case True{}:
      a
    case False{}:
      +rows = U32.min(U32.shln(1, d), (G.lay_h(l) - y0 : U32))
      GT.gt_region(a, G.Layout{G.lay_w(l), rows, G.lay_sb(l), d}, R.derive(seed, y0), hard)

def leaf(a: Array<U32>, +l: G.Layout, +y0: U32, +d: Nat, +seed: U32, +hard: U32) -> Array<U32>:
  leaf.go(U32.is_ge(y0, G.lay_h(l)), a, l, y0, d, seed, hard)

# One door between the upper band (rows [y0, y1)) and the lower band (rows
# [y1, y1 + 2^p)), at a random column, when the lower band has real rows.
def seam(real: Bool, a: Array<U32>, +l: G.Layout, +p: Nat, +y1: U32, +seed: U32) -> Array<U32>:
  match real:
    case False{}:
      a
    case True{}:
      +x = R.below(R.derive(seed, (y1 .|. 2147483648 : U32)), G.lay_w(l))
      +half = U32.shln(1, p)
      a = G.or_at(a, (U32.shln((half - 1 : U32), G.lay_sb(l)) .|. x : U32), 4)
      G.or_at(a, (U32.shln(half, G.lay_sb(l)) .|. x : U32), 1)

def patch(+d: Nat, leafy: Bool, a: Array<U32>, +l: G.Layout, +y0: U32, +seed: U32, +hard: U32) -> Array<U32>:
  match d:
    case 0n:
      leaf(a, l, y0, 0n, seed, hard)
    case 1n+p:
      match leafy:
        case True{}:
          leaf(a, l, y0, 1n+p, seed, hard)
        case False{}:
          match a:
            case ALeaf{v}:
              ALeaf{v}
            case ANode{xs, ys}:
              +y1 = (y0 + U32.shln(1, p) : U32)
              t b = patch(p, is_leaf(p, l, y0), xs, l, y0, seed, hard) patch(p, is_leaf(p, l, y1), ys, l, y1, seed, hard)
              seam(U32.is_lt(y1, G.lay_h(l)), ANode{t, b}, l, p, y1, seed)

# Generate a perfect maze over the whole layout `l` in `a` (all zeros).
def patch_grid(a: Array<U32>, +l: G.Layout, +seed: U32, +hard: U32) -> Array<U32>:
  patch(G.lay_rb(l), is_leaf(G.lay_rb(l), l, 0), a, l, 0, seed, hard)
