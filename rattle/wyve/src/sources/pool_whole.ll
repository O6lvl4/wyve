  ; With 32 bytes for what `calloc` keeps in front this takes whole pages of 2 MB, and then Linux has them begin where such a page
  ; does. Else the first and the last of them would be given 4 KB at a time. What is far too much is asked for as it is, and refused.
  %w.off = sub i64 %size, 4194304
  %w.is = icmp ult i64 %w.off, 70368744177664
  %w.more = add i64 %size, 2097183
  %w.pages = and i64 %w.more, -2097152
  %w.less = sub i64 %w.pages, 32
  %got = select i1 %w.is, i64 %w.less, i64 %size
