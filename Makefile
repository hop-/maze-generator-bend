# maze-generator-bend — build, check, test, prove and benchmark.
# Requires Bend 2.0.40 (https://bend-lang.com) and clang >= 14.

BEND ?= $(HOME)/.bend/bin/bend
export BEND_NO_TELEMETRY = 1

BIN := build/maze_generator_bend
TESTS := build/run_tests

.PHONY: all check build test proofs bench clean

all: build

check:
	$(BEND) main.bend --check-only
	$(BEND) tests/run.bend --check-only

build: | build-dir
	$(BEND) main.bend -o $(BIN)
	$(BEND) tests/run.bend -o $(TESTS)

build-dir:
	mkdir -p build

test: build
	./$(TESTS)
	sh tests/cli.sh $(BIN)

proofs:
	@echo "proofs: not yet implemented (plan 016, set 3-verify)"

bench:
	@echo "bench: not yet implemented (plan 016, set 3-verify)"

clean:
	rm -rf build
