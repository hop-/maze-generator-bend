import Base
import ./LAWS.bend as Laws
import ./src/grid.bend as G
import ./src/model.bend as M

# Proofs of LAWS.bend. Run: make proofs (bend PROOF.bend --verdict).

# Directions: case split; each case computes.

def Laws.opposite_involutive(d):
  match d:
    case G.N{}:
      {==}
    case G.E{}:
      {==}
    case G.S{}:
      {==}
    case G.W{}:
      {==}

def Laws.opposite_bits(d):
  match d:
    case G.N{}:
      {==}
    case G.E{}:
      {==}
    case G.S{}:
      {==}
    case G.W{}:
      {==}

# PRNG vectors: by computation.

def Laws.rng_next_1():
  {==}

def Laws.rng_next3_1():
  {==}

def Laws.rng_mix_1():
  {==}

def Laws.rng_derive_7_3():
  {==}

# Nat lemma: adding a successor on the right.
law add_succ_r:
  for a: Nat
  for +b: Nat
  {Nat.add(a, 1n+b) == 1n+Nat.add(a, b) : Nat}

def add_succ_r(a, b):
  match a:
    case 0n:
      {==}
    case 1n+p:
      %add_succ_r(p, b) : {1n+Nat.add(p, 1n+b) == 1n+_ : Nat}
      {==}

# cells(t) = 1 + edges(t), by induction on the merge tree.
#   node goal: add(cl, cr) == 2 + add(el, er)
#   add_succ_r turns 2 + add(el, er) into 1 + add(el, 1 + er) = add(1 + el, 1 + er),
#   then the two induction hypotheses replace 1 + el by cl and 1 + er by cr.
def Laws.split_tree_edges(t):
  match t:
    case M.PLeaf{k}:
      {==}
    case M.PNode{+l, +r}:
      %add_succ_r(M.edges(l), M.edges(r)) : {Nat.add(M.cells(l), M.cells(r)) == 1n+_ : Nat}
      %Laws.split_tree_edges(l) : {Nat.add(M.cells(l), M.cells(r)) == Nat.add(_, 1n+M.edges(r)) : Nat}
      %Laws.split_tree_edges(r) : {Nat.add(M.cells(l), M.cells(r)) == Nat.add(M.cells(l), _) : Nat}
      {==}

# Concrete mazes: the checker normalizes the generator and the validator.

def Laws.valid_growing_tree_s1():
  {==}

def Laws.valid_growing_tree_s2():
  {==}

def Laws.valid_patch_growing_tree_s1():
  {==}

def Laws.valid_patch_growing_tree_s2():
  {==}

def Laws.valid_recursive_division_s1():
  {==}

def Laws.valid_recursive_division_s2():
  {==}
