# Wyve and Accelerate

`bench/accelerate/run.sh` multiplies two n by n matrices of `float`: with `cblas_sgemm` from
Apple's Accelerate, and with [`product.wyv`](../../lean/tests/product.wyv), the three loops of a
textbook under `@product(require)`. The result has the bits those loops give: `product_correct`.

Apple M4 Pro, 28 December 2026, on a machine in ordinary use, one thread each: Accelerate is
told to use one. By default it takes more, and about doubles these numbers. GFLOPS, the range of
the medians of five runs:

| n | Accelerate | Wyve | Accelerate's time over Wyve's |
|---|---|---|---|
| 16 | 32 to 34 | 61 to 68 | 1.84 to 2.06 |
| 32 | 214 to 238 | 500 to 543 | 2.11 to 2.49 |
| 64 | 750 to 761 | 902 to 927 | 1.20 to 1.23 |
| 100 | 762 to 770 | 840 to 854 | 1.10 to 1.11 |
| 128 | 1332 to 1342 | 1322 to 1347 | 0.99 to 1.00 |
| 256 | 1644 to 1652 | 1575 to 1589 | 0.96 |
| 500 | 1560 to 1576 | 1501 to 1555 | 0.95 to 0.99 |
| 512 | 1638 to 1658 | 1569 to 1625 | 0.96 to 0.98 |
| 1000 | 1601 to 1656 | 1563 to 1599 | 0.96 to 0.98 |
| 1024 | 1433 to 1499 | 1590 to 1608 | 1.07 to 1.12 |
| 1500 | 1371 to 1514 | 1464 to 1572 | 1.02 to 1.08 |
| 2048 | 1402 to 1503 | 1391 to 1493 | 0.99 to 1.03 |

The unit's own limit, measured with nothing but its instruction for this, was 2009.
