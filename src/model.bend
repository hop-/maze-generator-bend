import Base

# A model of patch_growing_tree's merge structure, for the laws.
#
# A leaf is one band: its growing tree spans its 1+k real cells with k
# passages (that per-band fact is checked at runtime by the validator, not
# proven here). A node joins two bands with exactly one seam door. Bands made
# only of padding are skipped by the generator, so they don't appear here.
# LAWS.bend proves that every such tree has cells = 1 + passages, which is the
# edge count of a spanning tree.

type PT is Data:
  PLeaf{k: Nat}
  PNode{l: PT, r: PT}

def cells(t: PT) -> Nat:
  match t:
    case PLeaf{k}:
      1n+k
    case PNode{l, r}:
      Nat.add(cells(l), cells(r))

def edges(t: PT) -> Nat:
  match t:
    case PLeaf{k}:
      k
    case PNode{l, r}:
      1n+Nat.add(edges(l), edges(r))
