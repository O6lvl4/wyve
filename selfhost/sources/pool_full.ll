; A loop that makes an array from outside longer does not close a pool in each round: what grew would have to move out of it each time. Its pool opens once,
; before the loop, and closes when 256 KB have come together. With a fourth of that, arrays of some 30 KB moved so often that a loop that does nothing else took
; a third longer.
;
; In each round the loop itself asks only whether the next free byte is further than that from where it began to count, as unsigned numbers: this is so in
; another chunk, too. Then it asks here. Null: the pool is to close. Or else this is where to count from: the start of the chunk that is the newest now.
@wyve_pool_due = weak_odr hidden thread_local global i1 false
define weak_odr hidden ptr @wyve_pool_full({ptr, ptr} %m) nounwind noinline cold {
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool)
  %cur = load ptr, ptr %s
  %newest = getelementptr %wyve.pool, ptr %s, i64 0, i32 2
  %c = load ptr, ptr %newest
  %chunk = extractvalue {ptr, ptr} %m, 1
  %d = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool_due)
  %due = load i1, ptr %d
  %same = icmp eq ptr %c, %chunk
  %now = or i1 %due, %same
  br i1 %now, label %full, label %other
other:
  %start = getelementptr i8, ptr %c, i64 32
  %a = ptrtoint ptr %start to i64
  %b = ptrtoint ptr %cur to i64
  %used = sub i64 %b, %a
  %much = icmp ugt i64 %used, 262144
  br i1 %much, label %full, label %each
each:
  ; are there four chunks that came after the mark? Most have 64 KB, and each begins with the one before it
  %q = phi ptr [ %c, %other ], [ %before, %more ]
  %n = phi i64 [ 1, %other ], [ %n.1, %more ]
  %before = load ptr, ptr %q
  %is = icmp eq ptr %before, %chunk
  br i1 %is, label %on, label %more
more:
  %n.1 = add i64 %n, 1
  %many = icmp eq i64 %n.1, 4
  br i1 %many, label %full, label %each
on:
  ret ptr %start
full:
  store i1 false, ptr %d
  ret ptr null
}
; The pool of such a loop once more, after it has closed. What a loop makes until the next time goes into one chunk, which stays: four small ones would go back
; to the system and come again each time.
define weak_odr hidden {ptr, ptr} @wyve_pool_again() nounwind noinline {
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool)
  %cur = load ptr, ptr %s
  %s.end = getelementptr %wyve.pool, ptr %s, i64 0, i32 1
  %end = load ptr, ptr %s.end
  %a = ptrtoint ptr %cur to i64
  %b = ptrtoint ptr %end to i64
  %left = sub i64 %b, %a
  %few = icmp ult i64 %left, 327680
  br i1 %few, label %more, label %open
more:
  %new = call ptr @wyve_pool_grow(ptr %s, i64 0, i64 524288, i1 false)
  br label %open
open:
  %m = call {ptr, ptr} @wyve_pool_open()
  ret {ptr, ptr} %m
}
