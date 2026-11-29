# Benchmark results

Machine: 8 CPUs, Linux 6.18.63-3-MANJARO. bend 2.0.40, Zig 0.17.1 (ReleaseFast).
Seed 1, hardness 100, one run per row; times in ms. "Wall" includes writing the maze file.
Bend columns come from the program's own timers: grid generation, BFS exit placement, output.
Zig's growing_tree runs on one thread whatever -t says; Zig has no recursive_division.

| Size | Algorithm | Threads | Bend wall | Bend gen | Bend place | Bend output | Zig wall |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1024x1024 | growing_tree | 1 | 313 | 36 | 21 | 254 | 118 |
| 1024x1024 | growing_tree | 2 | 315 | 36 | 19 | 257 | 119 |
| 1024x1024 | growing_tree | 4 | 325 | 37 | 20 | 265 | 120 |
| 1024x1024 | growing_tree | 8 | 319 | 37 | 19 | 261 | 122 |
| 1024x1024 | patch_growing_tree | 1 | 317 | 43 | 17 | 255 | 109 |
| 1024x1024 | patch_growing_tree | 2 | 307 | 27 | 18 | 260 | 85 |
| 1024x1024 | patch_growing_tree | 4 | 296 | 16 | 18 | 259 | 80 |
| 1024x1024 | patch_growing_tree | 8 | 294 | 15 | 18 | 259 | 75 |
| 1024x1024 | recursive_division | 1 | 311 | 30 | 21 | 258 | n/a |
| 1024x1024 | recursive_division | 2 | 302 | 20 | 22 | 257 | n/a |
| 1024x1024 | recursive_division | 4 | 297 | 14 | 20 | 261 | n/a |
| 1024x1024 | recursive_division | 8 | 294 | 14 | 21 | 257 | n/a |
| 4096x4096 | growing_tree | 1 | 5835 | 700 | 382 | 4751 | 2029 |
| 4096x4096 | growing_tree | 2 | 5811 | 698 | 382 | 4728 | 2027 |
| 4096x4096 | growing_tree | 4 | 5666 | 697 | 382 | 4584 | 2028 |
| 4096x4096 | growing_tree | 8 | 5642 | 699 | 383 | 4557 | 2040 |
| 4096x4096 | patch_growing_tree | 1 | 5311 | 572 | 72 | 4664 | 1831 |
| 4096x4096 | patch_growing_tree | 2 | 5189 | 370 | 71 | 4745 | 1487 |
| 4096x4096 | patch_growing_tree | 4 | 4981 | 289 | 72 | 4617 | 1248 |
| 4096x4096 | patch_growing_tree | 8 | 5083 | 307 | 71 | 4701 | 1201 |
| 4096x4096 | recursive_division | 1 | 6015 | 943 | 363 | 4705 | n/a |
| 4096x4096 | recursive_division | 2 | 5661 | 569 | 364 | 4724 | n/a |
| 4096x4096 | recursive_division | 4 | 5474 | 386 | 361 | 4723 | n/a |
| 4096x4096 | recursive_division | 8 | 5570 | 411 | 370 | 4785 | n/a |
