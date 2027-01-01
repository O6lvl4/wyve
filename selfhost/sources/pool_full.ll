; A loop that makes an array from outside longer does not close a pool in each round: what grew would have to move out of it each time. Its pool opens once,
; before the loop. Has so much come together since then that it is worth it? Of a chunk that came later only what is in that counts.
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
  %is = icmp ugt i64 %used, 65536
OUTSIDE}
