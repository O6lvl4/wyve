# late FILE.ll: what a function takes of the stack behind anything else that it does, in text that wyvec wrote
late() { awk '/^define /{ f = $3; on = 0; next } /^}/ { on = 0 } /^[-a-zA-Z0-9_.$"]+:/ { next } / = alloca / { if (on) print "late:", f, $0; next } /^  / { on = 1 }' "$1"; }
# odd FILE.ll: the same once LLVM has put calls in place, where the size is no multiple of 16: there `probe-stack` moves the stack of an Arm by what it may not
# be moved by. Only what is not in the first block counts.
odd() { clang -O2 -Wno-override-module -S -emit-llvm "$1" -o - 2> /dev/null | awk '/^define /{ f = $0; sub(/^[^@]*/, "", f); sub(/\(.*/, "", f); b = 0; next } /^[-a-zA-Z0-9_.$"]+:/ { b++ } / = alloca / { if (b > 1) print "in the middle:", f, $0 }'; }
