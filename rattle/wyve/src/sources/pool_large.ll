  ; Linux gives memory 4 KB at a time when it is first written to. It may give 2 MB at a time here: that is asked 500 times less
  ; often. What it answers does not matter, and memory that nobody writes to stays an address.
  %large = icmp uge i64 %size, 4194304
  br i1 %large, label %ask, label %made
ask:
  %c.at = ptrtoint ptr %c to i64
  ; from the page on that it begins in: without that one, the first 2 MB would be given 4 KB at a time
  %c.page = and i64 %c.at, -4096
  %c.last = add i64 %c.at, %size
  %c.long = sub i64 %c.last, %c.page
  %c.whole = and i64 %c.long, -4096
  %c.from = inttoptr i64 %c.page to ptr
  %asked = call i32 @madvise(ptr %c.from, i64 %c.whole, i32 14)
  br label %made
made:
