# what moves the stack by more than 4096 at once, or by what nobody can tell from here. Without an argument it only says whether there is such a frame
far() { objdump -d "$1" | awk '/[ \t]sub[qx]?[ \t]/ && /(%rsp|sp, sp)/ { if ($0 ~ /%rsp[ \t]*(#.*)?$/) { if (match($0, /\$0x[0-9a-f]+/)) { h = substr($0, RSTART + 3, RLENGTH - 3); if (length(h) > 4 || (length(h) == 4 && h != "1000")) print "far:", $0 } else if ($0 !~ /\$/) print "far:", $0 } else if ($0 ~ /sp, sp, (x|#(0x)?[0-9a-f]+, lsl #12)/ && $0 !~ /#(0x)?1, lsl #12/) print "far:", $0 }'; }
pages() { objdump -d "$1" | grep -cE 'sub[qx]?[[:space:]]+(\$0x1000, ?%rsp|sp, sp, #(0x)?1, lsl #12)' | sed 's/^[1-9].*/by pages/'; }
# how many functions were looked at, and how many of them take something of the stack
looked() { objdump -d "$1" | awk '/^[0-9a-f]+ <.*>:/ { n++; new = 1 } /[ \t]sub[qx]?[ \t]/ && /(%rsp|sp, sp)/ { if (new) m++; new = 0 } END { print n + 0, "functions,", m + 0, "with a frame" }'; }
