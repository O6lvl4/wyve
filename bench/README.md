# Benchmarks

- [`accelerate`](accelerate/README.md): matrix products, beside Apple's Accelerate
- [`blood`](blood/README.md): the same programs in Wyve, Blood and C
- [`forms`](forms/speed.wyv): what Objective-C lets one write, against the plain loops it stands for
- [`sort`](sort/README.md): sorting structs by a block, against the standard sorts of C++, Rust and Blood

`wyvec peak` compares a kernel with the machine's own limit
([docs/proofs.md](../docs/proofs.md#peak-how-close-to-the-limit)).

The comparison with Zig, and the numbers that some files in `examples/` name, were made with the
earlier Racket compiler. They are at `c3ee6be`, with what it takes to run them.
