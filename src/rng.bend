import Base

# Deterministic 32-bit randomness. Every random choice in the generator is
# derived from the user seed through these functions, never from scheduling,
# so output does not depend on the thread count.

# xorshift32 (13, 17, 5). Zero is a fixed point: start from `derive`.
def next(+x: U32) -> U32:
  +a = (x .^. (x << 13n) : U32)
  +b = (a .^. (a >> 17n) : U32)
  (b .^. (b << 5n) : U32)

# murmur3 fmix32 finaliser: a bijection on U32, zero only for zero.
def mix(+x: U32) -> U32:
  +a = (x .^. (x >> 16n) : U32)
  +b = (a * 2246822507 : U32)
  +c = (b .^. (b >> 13n) : U32)
  +d = (c * 3266489909 : U32)
  (d .^. (d >> 16n) : U32)

# Independent stream for sub-task k (a band, a wall-tree node, a row, ...).
# Zero (xorshift's fixed point) needs one exact seed per stream, 1 in 2^32;
# it only makes that stream's choices constant, the maze stays valid.
def derive(+seed: U32, +k: U32) -> U32:
  mix((seed .^. mix((k + 2654435769 : U32)) : U32))

# Uniform-ish value in [0, n); n must be > 0 (modulo bias is accepted).
def below(+r: U32, +n: U32) -> U32:
  U32.mod(r, n)
