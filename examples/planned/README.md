# Planned

These do not compile yet. They show where Wyve is meant to go, and were written for an earlier compiler, which
is in the history before `c3ee6be`. The names and the grammar may be others by the time they work.

| | Needs |
|---|---|
| [`butterfly`](butterfly.wyv), [`complex-mul`](complex-mul.wyv), [`fft`](fft.wyv), [`fft-batch`](fft-batch.wyv), [`fft-butterfly`](fft-butterfly.wyv) | `@simd`: vectors in the source, with `shuffle` |
| [`batch`](batch.wyv) | `@batch`: written for one signal, compiled for eight at a time |
| [`manual`](manual.wyv) | `@stream`: stores that go past the cache, for arrays too large for it |

The test `examples` fails when one of them compiles, so that it is moved to [`examples/`](..).
