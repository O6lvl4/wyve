; A loop that makes an array from outside longer does not close a pool in each round: what grew would have to move out of it each time. Its pool opens once,
; before the loop. Has so much come together since then that it is worth it? It is if
; a whole chunk was filled since. In the one that came after the mark what is in it counts: a loop whose mark is near the end of a chunk would otherwise give
; one back and take it again in each round.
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
  %much = icmp ugt i64 %used, 65536
  ; a chunk begins with the one before it
  %before = load ptr, ptr %c
  %next = icmp eq ptr %before, %chunk
  %close = or i1 %same, %next
  %far = xor i1 %close, true
  %is = or i1 %much, %far
OUTSIDE}
