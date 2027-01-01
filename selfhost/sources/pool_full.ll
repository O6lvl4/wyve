; A loop that makes an array from outside longer does not close a pool in each round: what grew would have to move out of it each time. Its pool opens once,
; before the loop. Has so much come together since then that it is worth it? That is 256 KB, in the newest chunk, or so many chunks since the mark, most of which
; have 64 KB. With a fourth of that, arrays of some 30 KB moved so often that a loop that does nothing else took a third longer.
define weak_odr hidden i1 @wyve_pool_full({ptr, ptr} %m) nounwind {
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool)
  %cur = load ptr, ptr %s
  %newest = getelementptr %wyve.pool, ptr %s, i64 0, i32 2
  %c = load ptr, ptr %newest
  %was = extractvalue {ptr, ptr} %m, 0
  %chunk = extractvalue {ptr, ptr} %m, 1
  %same = icmp eq ptr %c, %chunk
  %start = getelementptr i8, ptr %c, i64 32
  %from = select i1 %same, ptr %was, ptr %start
  %a = ptrtoint ptr %from to i64
  %b = ptrtoint ptr %cur to i64
  %used = sub i64 %b, %a
  %much = icmp ugt i64 %used, 262144
  br i1 %much, label %yes, label %near
near:
  br i1 %same, label %few, label %older
older:
  %far = call i1 @wyve_pool_far(ptr %c, ptr %chunk)
  br i1 %far, label %yes, label %few
few:
OUTSIDEyes:
  ret i1 true
no:
  ret i1 false
}
; Are there four chunks or more that came after this one? Each begins with the one before it.
define weak_odr hidden i1 @wyve_pool_far(ptr %newest, ptr %chunk) nounwind noinline {
  br label %each
each:
  %c = phi ptr [ %newest, %0 ], [ %before, %more ]
  %n = phi i64 [ 1, %0 ], [ %n.1, %more ]
  %before = load ptr, ptr %c
  %is = icmp eq ptr %before, %chunk
  br i1 %is, label %found, label %more
more:
  %n.1 = add i64 %n, 1
  %many = icmp eq i64 %n.1, 4
  br i1 %many, label %found, label %each
found:
  %far = phi i1 [ false, %each ], [ true, %more ]
  ret i1 %far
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
