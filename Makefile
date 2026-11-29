# maze-generator-bend — build, check, test, prove and benchmark.
# Requires Bend 2.0.40 (https://bend-lang.com) and clang >= 14.

BEND ?= $(HOME)/.bend/bin/bend
export BEND_NO_TELEMETRY = 1

BIN := build/maze_generator_bend

.PHONY: all check build test proofs bench clean

all: build

check:
	$(BEND) main.bend --check-only

build: | build-dir
	$(BEND) main.bend -o $(BIN)

build-dir:
	mkdir -p build

test:
	@echo "test: not yet implemented (plan 016, set 3-verify)"

proofs:
	@echo "proofs: not yet implemented (plan 016, set 3-verify)"

bench:
	@echo "bench: not yet implemented (plan 016, set 3-verify)"

clean:
	rm -rf build
