# Maze Generator (Bend)

A maze generator written in [Bend 2](https://github.com/bendlang/bend), ported from the Zig
[maze-generator](https://github.com/hop-/maze-generator) to evaluate Bend's parallelism and
its laws-and-proofs system on a familiar app.

> Work in progress: see the sections below as they are filled in.

## Requirements

- Bend **2.0.40** (`curl -fsSL https://bend-lang.com/install.sh | sh`, installs to `~/.bend`)
- clang 14 or later (native builds)
- Bend checks bend-lang.com for updates once a day; the Makefile sets
  `BEND_NO_TELEMETRY=1` to turn that off.

## Build

```bash
make build      # build/maze_generator_bend
make check      # type-check and termination-check everything
```

## Usage

_Filled in as the CLI lands._

## License

MIT, see [LICENSE](LICENSE).
