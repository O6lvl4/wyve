set -e
S="sum_now sum_likely sum_likely_u4 sum_likely_u8"; F="fib_now fib_3"; [ -f more.sh ] && . ./more.sh
M=-march=native; [ "$(uname -m)" = arm64 ] && M=-mcpu=native
for f in ${O:-$S $F}; do clang -O3 $M -mllvm -unroll-threshold=150 -mllvm -inlinehint-threshold=700 -Wno-override-module -c $f.ll -o $f.o; done
clang -O3 $M "-DSUMS(X)=$(for f in $S; do printf "X($f) "; done)" "-DFIBS(X)=$(for f in $F; do printf "X($f) "; done)" m.c $(for f in ${O:-$S $F}; do echo $f.o; done) -o m && ./m
