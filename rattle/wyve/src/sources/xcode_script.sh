set -e
"$WYVEC" --diagnostics=clang header "$SCRIPT_INPUT_FILE_0" -o "$SCRIPT_OUTPUT_FILE_1"
mkdir -p "$DERIVED_FILE_DIR"
set --
# for the debugger in Debug, and fast in any other configuration
debug= how="-O3 -mllvm -unroll-threshold=150 -mllvm -inlinehint-threshold=700"
if [ "$CONFIGURATION" = Debug ]; then debug=--debug how=-O0; fi
for arch in $ARCHS; do
  export WYVE_SME=0
  if [ "$arch" = arm64 ] && [ "$PLATFORM_NAME" = macosx ]; then unset WYVE_SME; fi
  part="$DERIVED_FILE_DIR/wyve-$arch"
  "$WYVEC" --diagnostics=clang build "$SCRIPT_INPUT_FILE_0" --program $debug --dependencies "$DERIVED_FILE_DIR/wyve.d" -o "$part.ll"
  xcrun clang -target "$arch-apple-$LLVM_TARGET_TRIPLE_OS_VERSION$LLVM_TARGET_TRIPLE_SUFFIX" $how -Wno-override-module -c "$part.ll" -o "$part.o"
  set -- "$@" "$part.o"
done
xcrun lipo -create "$@" -output "$SCRIPT_OUTPUT_FILE_0"
