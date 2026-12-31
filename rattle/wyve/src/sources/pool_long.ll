  ; From 1 MB on a chunk takes 512 MB at once, of addresses: memory is what is written to. While on the way there by smaller chunks each of them
  ; would be copied into the next. With 1 GB in one piece x86 is slower: up to 1.3 times where a program runs for 10 ms. On Linux, with 32 bytes for `calloc` and 32 in front, these are whole pages of 2 MB.
  %l.off = sub i64 %asks, 1048576
  %l.is = icmp ult i64 %l.off, 535822336
  %l.each = xor i1 %alone, true
  %l.long = and i1 %l.is, %l.each
  %room = select i1 %l.long, i64 536870848, i64 %asks
