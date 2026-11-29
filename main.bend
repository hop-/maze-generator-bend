import Base
import ./src/grid.bend as G
import ./src/cli.bend as C
import ./src/gen.bend as GEN
import ./src/validate.bend as V
import ./src/render.bend as RD

# The IO shell: parse arguments, pick a seed, generate, optionally validate,
# and write the maze file row by row. Everything else is pure (src/).

def show_ms(+t0: Nat, +t1: Nat) -> String:
  Nat.show(Nat.sub(t1, t0)) ++ " ms"

def exit_if(bad: Bool) -> IO(Unit):
  match bad:
    case True{}:
      IO.exit(1)
    case False{}:
      IO.pure(Unit, Unit{})

def fail_write(f: File, e: U32 & String) -> IO(Unit):
  (code, msg) = e
  do IO<Unit>:
    File.close(f)
    IO.print_err("error: writing the maze file failed: " ++ msg)
    IO.exit(1)

def done_write(fr: File & Result<&1, &1, U32 & String, Unit>, +t1: Nat, bad: Bool) -> IO(Unit):
  (f, res) = fr
  match res:
    case Fail{e}:
      fail_write(f, e)
    case Done{u}:
      do IO<Unit>:
        File.close(f)
        t2 : Nat <- IO.now()
        IO.print("Output: " ++ show_ms(t1, t2))
        exit_if(bad)

# fr is the previous write's result: stop on failure, else write the current
# row's two lines and render the next row.
def write_rows(fuel: Nat, fr: File & Result<&1, &1, U32 & String, Unit>, r: Array<U32> & (String & String), +l: G.Layout, +y: U32, +start: U32, +finish: U32, +t1: Nat, bad: Bool) -> IO(Unit):
  match fuel:
    case 0n:
      (f, res) = fr
      match res:
        case Fail{e}:
          fail_write(f, e)
        case Done{u}:
          (g, cw) = r
          (c, w) = cw
          do IO<Unit>:
            fr2 : File & Result<&1, &1, U32 & String, Unit> <- File.write(f, c ++ w)
            done_write(fr2, t1, bad)
    case 1n+p:
      (f, res) = fr
      match res:
        case Fail{e}:
          fail_write(f, e)
        case Done{u}:
          (g, cw) = r
          (c, w) = cw
          do IO<Unit>:
            fr2 : File & Result<&1, &1, U32 & String, Unit> <- File.write(f, c ++ w)
            write_rows(p, fr2, RD.row_lines(g, l, (y + 1 : U32), start, finish), l, (y + 1 : U32), start, finish, t1, bad)

def write_maze(m: G.Maze, +out: String, +t1: Nat, bad: Bool) -> IO(Unit):
  match m:
    case G.Maze{g, +l, +s, +f, b}:
      do IO<Unit>:
        fh : File <- IO.try(File, File.open(out, "w"))
        fr : File & Result<&1, &1, U32 & String, Unit> <- File.write(fh, RD.top(l))
        write_rows(U32.to_nat((G.lay_h(l) - 1 : U32)), fr, RD.row_lines(g, l, 0, s, f), l, 0, s, f, t1, bad)

def print_rest(xs: List<String>) -> IO(Unit):
  match xs:
    case Nil{}:
      IO.pure(Unit, Unit{})
    case Con{h, t}:
      do IO<Unit>:
        IO.print_err("invalid: " ++ h)
        print_rest(t)

# Print the validation result; answers whether the maze is invalid.
def print_fails(xs: List<String>) -> IO(Bool):
  match xs:
    case Nil{}:
      do IO<Bool>:
        IO.print("valid")
        return False{}
    case Con{h, t}:
      do IO<Bool>:
        IO.print_err("invalid: " ++ h)
        print_rest(t)
        return True{}

def report_validation(r: G.Maze & List<String>, +out: String, +t1: Nat) -> IO(Unit):
  (m, xs) = r
  do IO<Unit>:
    bad : Bool <- print_fails(xs)
    write_maze(m, out, t1, bad)

def after_gen(check: Bool, m: G.Maze, +out: String, +t1: Nat) -> IO(Unit):
  match check:
    case False{}:
      write_maze(m, out, t1, False{})
    case True{}:
      report_validation(V.validate(m), out, t1)

def go(c: C.Config, +seed: U32) -> IO(Unit):
  match c:
    case C.Config{+w, +h, s, hs, +k, +a, +o, +b, va, he}:
      do IO<Unit>:
        IO.print("Generating maze: " ++ U32.show(w) ++ "x" ++ U32.show(h))
        IO.print("Using hardness level: " ++ U32.show(k))
        IO.print("Using seed: " ++ U32.show(seed))
        IO.print("Algorithm: " ++ C.alg_name(a))
        th : U32 <- IO.thread_count()
        IO.print("Threads: " ++ U32.show(th))
        +t0 : Nat <- IO.now()
        gb : Array<U32> & U32 = GEN.build(a, w, h, seed, k, b)
        +t1 : Nat <- IO.now()
        m : G.Maze = GEN.gen.fin(gb, G.layout(w, h), seed)
        +t2 : Nat <- IO.now()
        IO.print("Generation: " ++ show_ms(t0, t1))
        IO.print("Placement: " ++ show_ms(t1, t2))
        after_gen(va, m, o, t2)

# Seed from the OS when none was given (clock as a last resort).
def seed_io(r: Result<&1, &1, U32 & String, U32>) -> IO(U32):
  match r:
    case Done{v}:
      IO.pure(U32, v)
    case Fail{e}:
      do IO<U32>:
        t : Nat <- IO.now()
        return U32.from_nat(t)

def with_seed(+c: C.Config) -> IO(Unit):
  match c:
    case C.Config{w, h, +s, hs, k, a, o, b, va, he}:
      match hs:
        case True{}:
          go(c, s)
        case False{}:
          do IO<Unit>:
            r : Result<&1, &1, U32 & String, U32> <- IO.random_u32()
            seed : U32 <- seed_io(r)
            go(c, seed)

def is_help(c: C.Config) -> Bool:
  match c:
    case C.Config{w, h, s, hs, k, a, o, b, va, he}:
      he

def start.ok(help: Bool, +c: C.Config, +prog: String) -> IO(Unit):
  match help:
    case True{}:
      IO.write(C.help(prog))
    case False{}:
      with_seed(c)

def start(p: C.Parsed, +prog: String) -> IO(Unit):
  match p:
    case C.Err{msg}:
      do IO<Unit>:
        IO.print_err("error: " ++ msg)
        IO.exit(1)
    case C.Ok{+c}:
      start.ok(is_help(c), c, prog)

def dispatch(args: List<String>) -> IO(Unit):
  match args:
    case Nil{}:
      start(C.parse(Nil{}), "maze_generator_bend")
    case Con{prog, rest}:
      start(C.parse(rest), prog)

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    dispatch(args)
