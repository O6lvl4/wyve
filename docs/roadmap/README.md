# Wyve Roadmap

> Auto-generated from directory structure. Run `bash docs/roadmap/generate-readme.sh > docs/roadmap/README.md` to update.
>
> [GRAND_PLAN.md](GRAND_PLAN.md) — 5-phase strategy
>
> [STRATEGY.md](STRATEGY.md) — the fork after the BLAS wall (speed vs verification)

## Active

9 items

| Item | Description |
|------|-------------|
| [航空基準に近づける](active/airworthiness.md) | 航空基準(DO-178C)に近づけるための案。LLVM を信頼せず、証拠を出せるコンパイラにする |
| [@batch](active/batch-contract.md) | @batch — write one signal naively, wyvec lays it out signal-major and widens every op to the lanes |
| [Complex FFT](active/complex-fft.md) | @simd to a real FFT — complex (interleaved re/im) arithmetic and float8/16 networks |
| [Wyve v2 / almide-kernel — known gaps](active/known-gaps.md) | Wyve v2 / almide-kernel の既知の穴 — ベンチで勝ったが production を阻む欠点を優先順位付きで |
| [Lean 4 proofs](active/lean-proofs.md) | wyve-proofs — Lean 4 models of the analyses with soundness theorems |
| [LLVM Surface Coverage](active/llvm-surface-coverage.md) | Coverage matrix — every controllable LLVM semantic, owned as a verified contract |
| [PR #442: WASM desugar fallback for fused matrix ops (保全, NOT merged)](active/pr-442-matrix-wasm-desugar.md) |  |
| [Schedule composition](active/schedule-composition.md) | k-tiling, tile x interchange composition, tune sweeping schedules |
| [Wyve v2 — Almide-native scheduler](active/v2-almide-native.md) | Wyve v2 — Almide-native: algorithm/schedule 分離・メモリ階層第一級・契約はAlmideから導出・検証付きrewrite |

## On Hold

4 items

| Item | Description |
|------|-------------|
| [Almide bridge](on-hold/almide-bridge.md) | Almide x Wyve — auto-derived contracts, both Almide backends served (Rust link + wasm32, SIMD128 verified) |
| [GPU targets](on-hold/gpu-targets.md) | SPIR-V / NVPTX — the same contracts where they matter most |
| [Manual SIMD](on-hold/manual-simd.md) | @vectorize(manual) + float8 + slice loads — explicit lanes inside contract checking |
| [MLIR reconsideration](on-hold/mlir-reconsideration.md) | Trigger — if sema's affine analysis opens the polyhedral textbook, re-evaluate MLIR |

## Done

13 items

<details>
<summary>Show all 13 completed items</summary>

| Done | Item | Description |
|------|------|-------------|
