# Benchmark results

Machine: 8 CPUs, Linux 6.18.63-3-MANJARO. bend 2.0.40, Zig 0.17.1 (ReleaseFast).
Seed 1, hardness 100, one run per row; times in ms. "Wall" includes writing the maze file.
Bend columns come from the program's own timers: grid generation, BFS exit placement, output.
Zig's growing_tree runs on one thread whatever -t says; Zig has only growing_tree and patch_growing_tree.

| Size | Algorithm | Threads | Bend wall | Bend gen | Bend place | Bend output | Zig wall |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1024x1024 | growing_tree | 1 | 314 | 36 | 20 | 255 | 119 |
| 1024x1024 | growing_tree | 2 | 310 | 37 | 20 | 251 | 120 |
| 1024x1024 | growing_tree | 4 | 312 | 36 | 20 | 254 | 121 |
| 1024x1024 | growing_tree | 8 | 321 | 37 | 20 | 261 | 120 |
| 1024x1024 | patch_growing_tree | 1 | 322 | 42 | 17 | 259 | 109 |
| 1024x1024 | patch_growing_tree | 2 | 303 | 28 | 17 | 255 | 94 |
| 1024x1024 | patch_growing_tree | 4 | 302 | 17 | 18 | 264 | 78 |
| 1024x1024 | patch_growing_tree | 8 | 294 | 15 | 18 | 259 | 77 |
| 1024x1024 | recursive_division | 1 | 310 | 31 | 20 | 257 | n/a |
| 1024x1024 | recursive_division | 2 | 301 | 21 | 20 | 258 | n/a |
| 1024x1024 | recursive_division | 4 | 294 | 14 | 21 | 257 | n/a |
| 1024x1024 | recursive_division | 8 | 293 | 15 | 20 | 254 | n/a |
| 1024x1024 | sidewinder | 1 | 297 | 16 | 16 | 263 | n/a |
| 1024x1024 | sidewinder | 2 | 292 | 12 | 17 | 261 | n/a |
| 1024x1024 | sidewinder | 4 | 300 | 10 | 18 | 269 | n/a |
| 1024x1024 | sidewinder | 8 | 293 | 13 | 16 | 262 | n/a |
| 1024x1024 | binary_tree | 1 | 295 | 14 | 15 | 263 | n/a |
| 1024x1024 | binary_tree | 2 | 292 | 13 | 14 | 262 | n/a |
| 1024x1024 | binary_tree | 4 | 292 | 9 | 15 | 266 | n/a |
| 1024x1024 | binary_tree | 8 | 302 | 11 | 14 | 275 | n/a |
| 4096x4096 | growing_tree | 1 | 5828 | 710 | 386 | 4728 | 2012 |
| 4096x4096 | growing_tree | 2 | 5890 | 714 | 384 | 4790 | 2035 |
| 4096x4096 | growing_tree | 4 | 5806 | 710 | 381 | 4712 | 2034 |
| 4096x4096 | growing_tree | 8 | 5784 | 708 | 381 | 4692 | 2026 |
| 4096x4096 | patch_growing_tree | 1 | 5402 | 582 | 71 | 4746 | 1751 |
| 4096x4096 | patch_growing_tree | 2 | 5066 | 372 | 70 | 4620 | 1530 |
| 4096x4096 | patch_growing_tree | 4 | 5131 | 293 | 71 | 4764 | 1248 |
| 4096x4096 | patch_growing_tree | 8 | 5073 | 306 | 72 | 4690 | 1229 |
| 4096x4096 | recursive_division | 1 | 6070 | 973 | 363 | 4730 | n/a |
| 4096x4096 | recursive_division | 2 | 5664 | 595 | 366 | 4700 | n/a |
| 4096x4096 | recursive_division | 4 | 5509 | 397 | 366 | 4742 | n/a |
| 4096x4096 | recursive_division | 8 | 5471 | 410 | 361 | 4696 | n/a |
| 4096x4096 | sidewinder | 1 | 5466 | 415 | 288 | 4760 | n/a |
| 4096x4096 | sidewinder | 2 | 5070 | 292 | 288 | 4487 | n/a |
| 4096x4096 | sidewinder | 4 | 5124 | 245 | 288 | 4587 | n/a |
| 4096x4096 | sidewinder | 8 | 5346 | 288 | 286 | 4769 | n/a |
| 4096x4096 | binary_tree | 1 | 5310 | 299 | 298 | 4710 | n/a |
| 4096x4096 | binary_tree | 2 | 5087 | 233 | 302 | 4549 | n/a |
| 4096x4096 | binary_tree | 4 | 5267 | 222 | 302 | 4740 | n/a |
| 4096x4096 | binary_tree | 8 | 5319 | 284 | 298 | 4733 | n/a |
