import Base
import ./src/rng.bend as R
import ./src/grid.bend as G
import ./src/model.bend as M
import ./src/gen.bend as GEN
import ./src/validate.bend as V

# The claims this project makes, checked by `make proofs`
# (bend PROOF.bend --verdict). Each law is proven in PROOF.bend by a def of
# the same name. Proven: the direction algebra, the PRNG's exact outputs,
# the spanning-tree edge count of the patch merge model, and that each
# algorithm produces a valid 6x6 maze for two seeds. Not proven: that every
# generated maze is connected; the runtime validator and the test matrix
# check that.

# Directions.

law opposite_involutive:
  for d: G.Dir
  {G.opposite(G.opposite(d)) == d : G.Dir}

law opposite_bits:
  for d: G.Dir
  {G.bit(G.opposite(d)) == G.opp_bit(G.bit(d)) : U32}

# PRNG known-answer vectors (also computed independently in Python).

law rng_next_1:
  {R.next(1) == 270369 : U32}

law rng_next3_1:
  {R.next(R.next(R.next(1))) == 2647435461 : U32}

law rng_mix_1:
  {R.mix(1) == 1364076727 : U32}

law rng_derive_7_3:
  {R.derive(7, 3) == 1457955513 : U32}

# Patch merge model: a tree of bands joined by one door each spans its cells.

law split_tree_edges:
  for t: M.PT
  {M.cells(t) == 1n+M.edges(t) : Nat}

# Concrete mazes: the checker runs the generator and the validator.
# Algorithm ids: 0 growing_tree, 1 patch_growing_tree, 2 recursive_division.

law valid_growing_tree_s1:
  {V.validate_ok(GEN.gen(0, 6, 6, 1, 100, 0)) == True{} : Bool}

law valid_growing_tree_s2:
  {V.validate_ok(GEN.gen(0, 6, 6, 2, 100, 0)) == True{} : Bool}

law valid_patch_growing_tree_s1:
  {V.validate_ok(GEN.gen(1, 6, 6, 1, 100, 0)) == True{} : Bool}

law valid_patch_growing_tree_s2:
  {V.validate_ok(GEN.gen(1, 6, 6, 2, 100, 0)) == True{} : Bool}

law valid_recursive_division_s1:
  {V.validate_ok(GEN.gen(2, 6, 6, 1, 100, 0)) == True{} : Bool}

law valid_recursive_division_s2:
  {V.validate_ok(GEN.gen(2, 6, 6, 2, 100, 0)) == True{} : Bool}
