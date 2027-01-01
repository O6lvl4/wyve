# the same object with so many bytes of nothing before it: does squeeze take as long?
set -eu; T=$PWD
echo "model name: $(lscpu | grep -i 'model name' | sed 's/.*: *//')"
gh release download v0.9.0 -R wyve-lang/wyve -p "wyvec-linux-arm64.tar.xz"; tar xf wyvec-linux-arm64.tar.xz; W=$PWD/$(find wyvec-linux-arm64 -name wyvec -type f)
git clone -q https://github.com/wyve-lang/wyve src; git clone -q --depth 1 https://github.com/wyve-lang/bench bench; export WYVE_CACHE=
for k in f096d3c6e fc61c21a3; do
  (cd src; git checkout -q $k; "$W" run selfhost/scripts/build.wyv --release -- "$W" ../by-$k > /dev/null)
done
cat > linked.sh <<'F'
#!/bin/sh
case " $* " in *" -c "*|*" --version "*|*" -dumpmachine "*) exec clang "$@";; esac
exec clang "$PAD" "$@"
F
chmod +x linked.sh
for n in 0 64 128 192 256 320 384 448 512 768 1024 2048 4096; do printf '.text\n.p2align 6\n.space %d\n.section .note.GNU-stack,"",%%progbits\n' $n > pad.s; clang -c pad.s -o pad.$n.o
  for k in f096d3c6e fc61c21a3; do (cd bench/arena; PAD=$T/pad.$n.o WYVE_CLANG=$T/linked.sh WYVE_SOURCES=$T/src/selfhost/sources ../../by-$k exe main.wyv -o ../../$k.$n); done; done
for i in $(seq 300); do echo "squeeze $i 100000"; done > in.txt; echo >> in.txt
for go in 1 2 3; do for n in 0 64 128 192 256 320 384 448 512 768 1024 2048 4096; do for k in f096d3c6e fc61c21a3; do
  s=$(date +%s%N); ./$k.$n < in.txt > out.$k.$n; e=$(date +%s%N); cmp out.$k.$n out.f096d3c6e.0 && echo "row $k $n $(( (e - s) / 300000 ))"; done; done; done
nm f096d3c6e.0 | grep -i 'Squeeze_unpack_bits\|Squeeze_run_count_$'; nm fc61c21a3.0 | grep -i 'Squeeze_unpack_bits\|Squeeze_run_count_$'
