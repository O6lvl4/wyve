
; Linux gives memory 4 KB at a time when it is first written to. It may give 2 MB at a time from 4 MB on: that is asked 500 times less often. What it
; answers does not matter.
define linkonce_odr hidden void @wyve_large(ptr %p, i64 %bytes) nounwind noinline cold {
  %at = ptrtoint ptr %p to i64
  %page = and i64 %at, -4096
  %last = add i64 %at, %bytes
  %long = sub i64 %last, %page
  %whole = and i64 %long, -4096
  %from = inttoptr i64 %page to ptr
  %asked = call i32 @madvise(ptr %from, i64 %whole, i32 14)
  ret void
}
