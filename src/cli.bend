import Base
import ./grid.bend as G

# Command-line parsing, pure. Mirrors the Zig tool's flags (src/options.zig),
# plus --braid and --validate. Threads are a runtime option in Bend
# (+RTS --threads N -RTS), so there is no -t.

# Algorithm ids.
def ALG_GROWING_TREE() -> U32:
  0

def ALG_PATCH() -> U32:
  1

def ALG_DIVISION() -> U32:
  2

def ALG_SIDEWINDER() -> U32:
  3

def ALG_BINARY_TREE() -> U32:
  4

def ALG_UNKNOWN() -> U32:
  99

def alg_name.n(n: Nat) -> String:
  match n:
    case 0n:
      "growing_tree"
    case 1n+a:
      match a:
        case 0n:
          "patch_growing_tree"
        case 1n+b:
          match b:
            case 0n:
              "recursive_division"
            case 1n+c:
              match c:
                case 0n:
                  "sidewinder"
                case 1n+d:
                  match d:
                    case 0n:
                      "binary_tree"
                    case 1n+e:
                      "unknown"

def alg_name(+a: U32) -> String:
  alg_name.n(U32.to_nat(U32.min(a, 5)))

def alg_of(+s: String) -> U32:
  G.sel(String.eq(s, "growing_tree"), 0, G.sel(String.eq(s, "patch_growing_tree"), 1, G.sel(String.eq(s, "recursive_division"), 2, G.sel(String.eq(s, "sidewinder"), 3, G.sel(String.eq(s, "binary_tree"), 4, 99)))))

# Algorithms this build implements (the help text lists exactly these).
def implemented(+a: U32) -> Bool:
  U32.is_lt(a, 3)

def ALGORITHMS() -> String:
  "growing_tree patch_growing_tree recursive_division"

type Config is Data:
  Config{w: U32, h: U32, seed: U32, has_seed: Bool, hard: U32, alg: U32, out: String, braid: U32, validate: Bool, help: Bool}

def defaults() -> Config:
  Config{20, 20, 0, False{}, 100, 0, "maze.txt", 0, False{}, False{}}

type Parsed is Data:
  Ok{cfg: Config}
  Err{msg: String}

type Flag is Data:
  FWidth{}
  FHeight{}
  FSeed{}
  FHard{}
  FAlg{}
  FOut{}
  FBraid{}
  FValidate{}
  FHelp{}
  FUnknown{}

def pick(c: Bool, a: Flag, b: Flag) -> Flag:
  match c:
    case True{}:
      a
    case False{}:
      b

def is2(+s: String, a: String, b: String) -> Bool:
  String.eq(s, a) || String.eq(s, b)

def classify(+s: String) -> Flag:
  pick(is2(s, "-W", "--width"), FWidth{}, pick(is2(s, "-H", "--height"), FHeight{}, pick(is2(s, "-s", "--seed"), FSeed{}, pick(is2(s, "-l", "--level") || String.eq(s, "--hardness"), FHard{}, pick(is2(s, "-a", "--algorithm"), FAlg{}, pick(is2(s, "-o", "--output"), FOut{}, pick(String.eq(s, "--braid"), FBraid{}, pick(String.eq(s, "--validate"), FValidate{}, pick(is2(s, "-h", "--help"), FHelp{}, FUnknown{})))))))))

def needs_value(f: Flag) -> Bool:
  match f:
    case FValidate{}:
      False{}
    case FHelp{}:
      False{}
    case FUnknown{}:
      False{}
    case FWidth{}:
      True{}
    case FHeight{}:
      True{}
    case FSeed{}:
      True{}
    case FHard{}:
      True{}
    case FAlg{}:
      True{}
    case FOut{}:
      True{}
    case FBraid{}:
      True{}

# Apply a numeric value to the matching field.
def set_num(f: Flag, c: Config, +v: U32) -> Config:
  match f:
    case FWidth{}:
      match c:
        case Config{w, h, s, hs, k, a, o, b, va, he}:
          Config{v, h, s, hs, k, a, o, b, va, he}
    case FHeight{}:
      match c:
        case Config{w, h, s, hs, k, a, o, b, va, he}:
          Config{w, v, s, hs, k, a, o, b, va, he}
    case FSeed{}:
      match c:
        case Config{w, h, s, hs, k, a, o, b, va, he}:
          Config{w, h, v, True{}, k, a, o, b, va, he}
    case FHard{}:
      match c:
        case Config{w, h, s, hs, k, a, o, b, va, he}:
          Config{w, h, s, hs, v, a, o, b, va, he}
    case FBraid{}:
      match c:
        case Config{w, h, s, hs, k, a, o, b, va, he}:
          Config{w, h, s, hs, k, a, o, v, va, he}
    case FAlg{}:
      c
    case FOut{}:
      c
    case FValidate{}:
      c
    case FHelp{}:
      c
    case FUnknown{}:
      c

def with_alg(c: Config, +v: U32) -> Config:
  match c:
    case Config{w, h, s, hs, k, a, o, b, va, he}:
      Config{w, h, s, hs, k, v, o, b, va, he}

def with_out(c: Config, v: String) -> Config:
  match c:
    case Config{w, h, s, hs, k, a, o, b, va, he}:
      Config{w, h, s, hs, k, a, v, b, va, he}

def with_validate(c: Config) -> Config:
  match c:
    case Config{w, h, s, hs, k, a, o, b, va, he}:
      Config{w, h, s, hs, k, a, o, b, True{}, he}

def with_help(c: Config) -> Config:
  match c:
    case Config{w, h, s, hs, k, a, o, b, va, he}:
      Config{w, h, s, hs, k, a, o, b, va, True{}}

def num_fit(big: Bool, +n: Nat, f: Flag, c: Config, +flag: String, +v: String) -> Parsed:
  match big:
    case True{}:
      Err{"number too large for " ++ flag ++ ": '" ++ v ++ "' (max 4294967295)"}
    case False{}:
      Ok{set_num(f, c, U32.from_nat(n))}

# Nat.read rejects signs and junk; U32.read would wrap silently on overflow.
def num_or_err(m: Maybe<&2, Nat>, f: Flag, c: Config, +flag: String, +v: String) -> Parsed:
  match m:
    case None{}:
      Err{"invalid number for " ++ flag ++ ": '" ++ v ++ "'"}
    case Some{+n}:
      num_fit(Nat.is_gt(n, 4294967295n), n, f, c, flag, v)

def sel_parsed(b: Bool, x: Parsed, y: Parsed) -> Parsed:
  match b:
    case True{}:
      x
    case False{}:
      y

def alg_or_err(+a: U32, c: Config, +v: String) -> Parsed:
  sel_parsed(U32.is_eq(a, 99), Err{"unknown algorithm: '" ++ v ++ "' (available: " ++ ALGORITHMS() ++ ")"}, Ok{with_alg(c, a)})

def apply_num(f: Flag, +flag: String, +v: String, acc: Parsed) -> Parsed:
  match acc:
    case Err{m}:
      Err{m}
    case Ok{c}:
      num_or_err(Nat.read(v), f, c, flag, v)

def apply_value(f: Flag, +flag: String, +v: String, acc: Parsed) -> Parsed:
  match f:
    case FAlg{}:
      match acc:
        case Err{m}:
          Err{m}
        case Ok{c}:
          alg_or_err(alg_of(v), c, v)
    case FOut{}:
      match acc:
        case Err{m}:
          Err{m}
        case Ok{c}:
          Ok{with_out(c, v)}
    case FWidth{}:
      apply_num(FWidth{}, flag, v, acc)
    case FHeight{}:
      apply_num(FHeight{}, flag, v, acc)
    case FSeed{}:
      apply_num(FSeed{}, flag, v, acc)
    case FHard{}:
      apply_num(FHard{}, flag, v, acc)
    case FBraid{}:
      apply_num(FBraid{}, flag, v, acc)
    case FValidate{}:
      acc
    case FHelp{}:
      acc
    case FUnknown{}:
      acc

def apply_flag(f: Flag, +flag: String, acc: Parsed) -> Parsed:
  match f:
    case FValidate{}:
      match acc:
        case Err{m}:
          Err{m}
        case Ok{c}:
          Ok{with_validate(c)}
    case FHelp{}:
      match acc:
        case Err{m}:
          Err{m}
        case Ok{c}:
          Ok{with_help(c)}
    case FUnknown{}:
      match acc:
        case Err{m}:
          Err{m}
        case Ok{c}:
          Err{"unknown option: '" ++ flag ++ "' (see --help)"}
    case FWidth{}:
      acc
    case FHeight{}:
      acc
    case FSeed{}:
      acc
    case FHard{}:
      acc
    case FAlg{}:
      acc
    case FOut{}:
      acc
    case FBraid{}:
      acc

def step.c(nv: Bool, f: Flag, +flag: String, rest: List<String>, acc: Parsed) -> List<String> & Parsed:
  match nv:
    case False{}:
      (rest, apply_flag(f, flag, acc))
    case True{}:
      match rest:
        case Nil{}:
          (Nil{}, Err{"missing value for " ++ flag})
        case Con{v, r2}:
          (r2, apply_value(f, flag, v, acc))

def step.a(args: List<String>, acc: Parsed) -> List<String> & Parsed:
  match args:
    case Nil{}:
      (Nil{}, acc)
    case Con{+flag, rest}:
      step.c(needs_value(classify(flag)), classify(flag), flag, rest, acc)

def step(s: List<String> & Parsed) -> List<String> & Parsed:
  (args, acc) = s
  step.a(args, acc)

def parse.go(fuel: Nat, s: List<String> & Parsed) -> Parsed:
  match fuel:
    case 0n:
      (args, acc) = s
      acc
    case 1n+p:
      parse.go(p, step(s))

# Reject values the generator cannot honour. Help skips the checks.
def check.c(c: Config) -> Parsed:
  match c:
    case Config{+w, +h, s, hs, +k, +a, o, b, va, he}:
      match he:
        case True{}:
          Ok{Config{w, h, s, hs, k, a, o, b, va, True{}}}
        case False{}:
          +ok = {Ok{Config{w, h, s, hs, k, a, o, b, va, False{}}} : Parsed}
          +e4 = sel_parsed(Bool.not(implemented(a)), Err{"algorithm '" ++ alg_name(a) ++ "' is not implemented yet (available: " ++ ALGORITHMS() ++ ")"}, ok)
          +e3 = sel_parsed(U32.is_gt(k, 255), Err{"hardness must be 0-255, got " ++ U32.show(k)}, e4)
          +e2 = sel_parsed(Nat.is_gt(G.lay_depth(G.layout(w, h)), 24n), Err{"maze too large: " ++ U32.show(w) ++ "x" ++ U32.show(h) ++ " pads to more than 2^24 cells (limit e.g. 4096x4096)"}, e3)
          sel_parsed(U32.is_zero(w) || U32.is_zero(h), Err{"width and height must be at least 1"}, e2)

def check(p: Parsed) -> Parsed:
  match p:
    case Err{m}:
      Err{m}
    case Ok{c}:
      check.c(c)

# Parse the arguments after the program name. 1024 steps bound the loop
# (each step consumes at least one argument).
def parse(args: List<String>) -> Parsed:
  check(parse.go(1024n, (args, Ok{defaults()})))

def help(+prog: String) -> String:
  "Usage: " ++ prog ++ " [option [value]]\n" ++
  "Options:\n" ++
  "  --help, -h              Show this help message\n" ++
  "  --width, -W <value>     Set the width of the maze (default: 20)\n" ++
  "  --height, -H <value>    Set the height of the maze (default: 20)\n" ++
  "  --seed, -s <value>      Set the random seed, 0-4294967295 (default: random)\n" ++
  "  --level, -l <level>     Set the hardness level (default: 100)\n" ++
  "                          Possible values: 0-255 (growing tree algorithms; ignored by recursive_division)\n" ++
  "  --algorithm, -a <name>  Set the generation algorithm (default: growing_tree)\n" ++
  "                          Available algorithms: " ++ ALGORITHMS() ++ "\n" ++
  "  --output, -o <path>     Set the output file path (default: maze.txt)\n" ++
  "  --braid <n>             Open up to n extra walls, adding loops (default: 0)\n" ++
  "  --validate              Check the generated maze; exit 1 if it is invalid\n" ++
  "Threads are a Bend runtime option: " ++ prog ++ " ... +RTS --threads N -RTS\n" ++
  "Mazes are at most 2^24 cells after padding each side to a power of two.\n"
