  ; From 1 MB on a chunk takes 128 MB at once. Linux gives only what is written to, and 2 MB at a time, while on the way there by smaller
  ; chunks each of them would be copied into the next. With 32 bytes for `calloc` and 32 in front these are whole pages of 2 MB.
  %l.off = sub i64 %asks, 1048576
  %l.is = icmp ult i64 %l.off, 133169088
  %l.each = xor i1 %alone, true
  %l.long = and i1 %l.is, %l.each
  %room = select i1 %l.long, i64 134217664, i64 %asks
