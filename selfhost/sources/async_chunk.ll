
; Chunks on a Mac, in a program with tasks. Each task has a pool, so that large chunks come and go all the time. Most of such a chunk is only addresses. But `calloc`
; there keeps what it was given back, and when it gives that out again, it writes zeros to all of it: 512 MB for one large array. New pages are zero without that.
define weak_odr hidden ptr @wyve_async_chunk(i64 %size) nounwind noinline cold {
  %long = icmp uge i64 %size, 268435456
  br i1 %long, label %pages, label %plain
pages:
  %p = call ptr @mmap(ptr null, i64 %size, i32 3, i32 4098, i32 -1, i64 0)
  %a = ptrtoint ptr %p to i64
  %bad = icmp eq i64 %a, -1
  %r = select i1 %bad, ptr null, ptr %p
  ret ptr %r
plain:
  %c = call ptr @calloc(i64 1, i64 %size)
  ret ptr %c
}

; a chunk says itself where it ends, and so which of the two it was
define weak_odr hidden void @wyve_async_chunk_gone(ptr %c) nounwind noinline cold {
  %end.p = getelementptr i8, ptr %c, i64 8
  %end = load ptr, ptr %end.p
  %a = ptrtoint ptr %c to i64
  %b = ptrtoint ptr %end to i64
  %size = sub i64 %b, %a
  %long = icmp uge i64 %size, 268435456
  br i1 %long, label %pages, label %plain
pages:
  %u = call i32 @munmap(ptr %c, i64 %size)
  ret void
plain:
  call void @free(ptr %c)
  ret void
}
declare ptr @mmap(ptr, i64, i32, i32, i32, i64)
declare i32 @munmap(ptr, i64)
