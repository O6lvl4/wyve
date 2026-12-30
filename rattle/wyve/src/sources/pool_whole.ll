  ; `calloc` has written in front of a large chunk, so its first 2 MB are given 4 KB at a time. They stay empty, if there is room.
  %w.end = ptrtoint ptr %end to i64
  %w.c = ptrtoint ptr %c to i64
  %w.size = sub i64 %w.end, %w.c
  %w.first = ptrtoint ptr %first to i64
  %w.more = add i64 %w.first, 2097151
  %w.page = and i64 %w.more, -2097152
  %w.skip = sub i64 %w.page, %w.first
  %w.left = sub i64 %w.end, %w.page
  %w.long = icmp uge i64 %w.size, 134217696
  %w.has = icmp uge i64 %w.left, %up
  %w.is = and i1 %w.long, %w.has
  %w.by = select i1 %w.is, i64 %w.skip, i64 0
  %at = getelementptr i8, ptr %first, i64 %w.by
