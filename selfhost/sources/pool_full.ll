; A loop that makes an array from outside longer does not close a pool in each round: what grew would have to move out of it each time. Its pool
; closes when 256 KB have come together. If more than a fourth of that would have to move out, it begins anew behind it instead, and what lies before stays. So
; little is copied for what is given back, and what stays is no more than a few times of what the loop needs anyway.
;
; The pool opens only when a loop asks here for the first time: what it made until then stays. While the chunks are small it waits for 4 MB, as giving back costs new
; memory the first time, which a short program should not have to pay for. And if the pool has come to a
; large chunk by itself, as it does when an array there gets longer, it only begins anew from here: what lies in the small ones before it stays, once.
;
; In each round the loop itself asks only whether the next free byte is further than 256 KB from where it began to count, as unsigned numbers: this is so in
; another chunk, too. Then it asks here, and says how many bytes would move. Null: the pool is to close. 1: it is to begin
; from here, without that. Or else this is where to count from now on.
@wyve_pool_due = weak_odr hidden thread_local global i1 false
define weak_odr hidden ptr @wyve_pool_full({ptr, ptr} %m, i64 %moves) nounwind noinline cold {
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool)
  %cur = load ptr, ptr %s
  %newest = getelementptr %wyve.pool, ptr %s, i64 0, i32 2
  %c = load ptr, ptr %newest
  %was = extractvalue {ptr, ptr} %m, 0
  %chunk = extractvalue {ptr, ptr} %m, 1
  %d = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool_due)
  %due = load i1, ptr %d
  store i1 false, ptr %d
  ; the pool of this loop is not open yet
  %none = icmp eq ptr %chunk, null
  br i1 %none, label %skip, label %count
count:
  br label %each
each:
  ; from the mark on: a chunk begins with the one before it, and then says where it ends
  %q = phi ptr [ %c, %count ], [ %before, %more ]
  %until = phi ptr [ %cur, %count ], [ %b.end, %more ]
  %sum = phi i64 [ 0, %count ], [ %sum.1, %more ]
  %u = ptrtoint ptr %until to i64
  %is = icmp eq ptr %q, %chunk
  br i1 %is, label %first, label %more
more:
  %q.a = ptrtoint ptr %q to i64
  %in = sub i64 %u, %q.a
  %sum.1 = add i64 %sum, %in
  %before = load ptr, ptr %q
  %b.end.p = getelementptr i8, ptr %before, i64 8
  %b.end = load ptr, ptr %b.end.p
  br label %each
first:
  %w = ptrtoint ptr %was to i64
  %rest = sub i64 %u, %w
  %all = add i64 %sum, %rest
  %four = shl i64 %moves, 2
  %little = icmp uge i64 %all, %four
  %c.end.p = getelementptr i8, ptr %c, i64 8
  %c.end = load ptr, ptr %c.end.p
  %c.a = ptrtoint ptr %c to i64
  %c.b = ptrtoint ptr %c.end to i64
  %size = sub i64 %c.b, %c.a
  %large = icmp uge i64 %size, TURN_CHUNK
  %least = select i1 %large, i64 TURN_DUE, i64 TURN_FIRST
  %much = icmp ugt i64 %all, %least
  %enough = or i1 %much, %due
  %other = icmp ne ptr %c, %chunk
  %anew.0 = and i1 %large, %other
  %anew = and i1 %anew.0, %enough
  br i1 %anew, label %skip, label %ask
skip:
  ret ptr inttoptr (i64 1 to ptr)
ask:
  br i1 %enough, label %which, label %no
which:
  ; a large array that grew stays where it is, and so does what lies before it: there is less of that than four times the array
  br i1 %little, label %yes, label %skip
yes:
  ret ptr null
no:
  %start = getelementptr i8, ptr %c, i64 32
  ret ptr %start
}
; How many bytes of this array would move: none, if it is where it was when the pool opened, or in a place of its own
define weak_odr hidden i64 @wyve_pool_moves(ptr %now, ptr %then, i64 %bytes) nounwind noinline cold {
  %same = icmp eq ptr %now, %then
  br i1 %same, label %no, label %look
look:
OWNyes:
  ret i64 %bytes
no:
  ret i64 0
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
  %few = icmp ult i64 %left, TURN_ROOM
  br i1 %few, label %more, label %open
more:
  %new = call ptr @wyve_pool_grow(ptr %s, i64 0, i64 TURN_CHUNK, i1 false)
  br label %open
open:
  %m = call {ptr, ptr} @wyve_pool_open()
  ret {ptr, ptr} %m
}
