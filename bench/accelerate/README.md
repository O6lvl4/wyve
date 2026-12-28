# Wyve and Accelerate

`bench/accelerate/run.sh` multiplies two n by n matrices of `float`: with `cblas_sgemm` from
Apple's Accelerate, and with [`product.wyv`](../../lean/tests/product.wyv), the three loops of a
textbook under `@product(require)` or `@product(require, threads: 2)`. The results have the bits
those loops give: `product_correct`, `product_parts`.

Apple M4 Pro, 28 December 2026, on a machine in ordinary use. GFLOPS, the range of the medians
of five runs.

Accelerate as it comes, and Wyve with two threads. Up to about n = 180 Wyve uses one:

| n | Accelerate | Wyve | Accelerate's time over Wyve's |
|---|---|---|---|
| 16 | 43 to 44 | 174 to 174 | 3.95 to 4.05 |
| 32 | 254 to 304 | 548 to 610 | 1.85 to 2.40 |
| 64 | 803 to 830 | 1030 to 1051 | 1.24 to 1.31 |
| 100 | 759 to 814 | 897 to 921 | 1.11 to 1.18 |
| 128 | 1390 to 1436 | 1388 to 1411 | 0.97 to 1.00 |
| 200 | 1302 to 1353 | 1388 to 1520 | 1.03 to 1.17 |
| 256 | 1658 to 1736 | 2018 to 2230 | 1.16 to 1.34 |
| 500 | 2410 to 2484 | 2362 to 2568 | 0.95 to 1.06 |
| 512 | 2575 to 2635 | 2377 to 2564 | 0.90 to 0.99 |
| 1000 | 3379 to 3556 | 3213 to 3254 | 0.91 to 0.95 |
| 1024 | 3138 to 3213 | 3271 to 3307 | 1.02 to 1.05 |
| 1500 | 3355 to 3554 | 3071 to 3268 | 0.89 to 0.92 |
| 2048 | 2974 to 3165 | 2975 to 3114 | 0.97 to 1.01 |
| 3000 | 2996 to 3090 | 2951 to 3012 | 0.96 to 0.99 |

One thread each, which Accelerate is told to keep to:

| n | Accelerate | Wyve | Accelerate's time over Wyve's |
|---|---|---|---|
| 16 | 41 to 43 | 99 to 161 | 2.29 to 3.72 |
| 32 | 258 to 294 | 584 to 600 | 1.98 to 2.28 |
| 64 | 786 to 807 | 964 to 1054 | 1.20 to 1.32 |
| 100 | 804 to 813 | 911 to 923 | 1.12 to 1.14 |
| 128 | 1399 to 1425 | 1376 to 1400 | 0.98 to 1.00 |
| 200 | 1345 to 1349 | 1177 to 1198 | 0.87 to 0.89 |
| 256 | 1697 to 1729 | 1603 to 1629 | 0.94 to 0.94 |
| 500 | 1615 to 1699 | 1553 to 1627 | 0.96 to 0.97 |
| 512 | 1658 to 1793 | 1631 to 1712 | 0.95 to 0.98 |
| 1000 | 1765 to 1833 | 1701 to 1762 | 0.95 to 0.97 |
| 1024 | 1633 to 1654 | 1775 to 1804 | 1.08 to 1.09 |
| 1500 | 1563 to 1686 | 1606 to 1721 | 0.99 to 1.07 |
| 2048 | 1599 to 1715 | 1597 to 1655 | 0.95 to 1.00 |
| 3000 | 1528 to 1565 | 1526 to 1562 | 0.98 to 1.01 |

One matrix unit's own limit, measured with nothing but its instruction for this, was 2009. This
machine seems to have two for its fast cores. Which of them a thread uses is up to the system:
for about 10 ms after the first product by two threads both used the same one here, and at
n = 200 two were then slower than one.
