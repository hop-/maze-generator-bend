# maze-generator-bend — build, check, test, prove and benchmark.
# Requires Bend 2.0.40 (https://bend-lang.com) and clang >= 14.

BEND ?= $(HOME)/.bend/bin/bend
export BEND_NO_TELEMETRY = 1

BIN := build/maze_generator_bend
TESTS := build/run_tests

.PHONY: all check build test proofs verdict bench clean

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

# Laws (LAWS.bend) proven in PROOF.bend; src/ must stay free of @unsafe code
# and foreign imports so the proofs can be rechecked by the proven kernel.
proofs:
	@if grep -nE '@unsafe|^def [A-Za-z0-9_.]+\?\(|import "' src/*.bend; then \
		echo "src/ must not use @unsafe, unchecked defs or foreign imports"; exit 1; fi
	$(BEND) PROOF.bend

# Recheck with Bend's Lean-proven kernel (needs Lean v4.34.0 via elan).
verdict:
	PATH="$(HOME)/.elan/bin:$$PATH" $(BEND) PROOF.bend --verdict

# Bend vs Zig timing table in bench/results.md (ZIG_MG_DIR=../maze-generator).
bench:
	BEND=$(BEND) sh bench.sh

clean:
	rm -rf build
