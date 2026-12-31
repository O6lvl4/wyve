  ; From 1 MB on a chunk takes 1 GB at once, of addresses: memory is what is written to. While on the way there by smaller chunks each of them
  ; would be copied into the next. On Linux, with 32 bytes for `calloc` and 32 in front, these are whole pages of 2 MB.
  %l.off = sub i64 %asks, 1048576
  %l.is = icmp ult i64 %l.off, 1072693184
  %l.each = xor i1 %alone, true
  %l.long = and i1 %l.is, %l.each
  %room = select i1 %l.long, i64 1073741760, i64 %asks
