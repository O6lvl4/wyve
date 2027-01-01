  ; Linux gives memory 4 KB at a time when it is first written to. It may give 2 MB at a time here: that is asked 500 times less
  ; often. What it answers does not matter, and memory that nobody writes to stays an address.
  %large = icmp uge i64 %got, 8388608
  br i1 %large, label %ask, label %made
ask:
  %c.at = ptrtoint ptr %c to i64
  ; The first 4 MB are left as they are: most programs need no more than some of that, and would hold 2 MB for each short text
  ; (14 asks for large pages, and 15 for none)
  %c.begin = and i64 %c.at, -4096
  %c.first = inttoptr i64 %c.begin to ptr
  %small = call i32 @madvise(ptr %c.first, i64 4194304, i32 15)
  %c.after = add i64 %c.at, 4194304
  %c.page = and i64 %c.after, -4096
  %c.last = add i64 %c.at, %got
  %c.long = sub i64 %c.last, %c.page
  %c.whole = and i64 %c.long, -4096
  %c.from = inttoptr i64 %c.page to ptr
  %asked = call i32 @madvise(ptr %c.from, i64 %c.whole, i32 14)
  br label %made
made:
