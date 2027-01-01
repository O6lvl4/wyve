
; A place of its own for a large array that had to move. It has many more addresses than it needs, and gets longer where it is: the system gives memory
; only for what is written to. So no old one stays behind for each time that it grew. The place goes when the pool closes that it was made in.
%wyve.place = type { ptr, ptr, ptr, ptr, i64 } ; the one before, its end, the chunk and the next free byte of the pool when it was made, and how much was used
@wyve_pool_places = weak_odr hidden thread_local global ptr null
; how many there are in all threads: with none, a pool that closes asks no more than that
@wyve_pool_placed = weak_odr hidden global i64 0

; before a pool closes: `s` is the state of the thread, and `cur` and `chunk` are the mark of the pool
define weak_odr hidden void @wyve_pool_leave(ptr %s, ptr %cur, ptr %chunk) nounwind alwaysinline {
  %many = load atomic i64, ptr @wyve_pool_placed monotonic, align 8
  %none = icmp eq i64 %many, 0
  br i1 %none, label %done, label %some, !prof !{!"branch_weights", i32 64, i32 1}
some:
  call void @wyve_pool_leave_some(ptr %s, ptr %cur, ptr %chunk)
  br label %done
done:
  ret void
}

define weak_odr hidden void @wyve_pool_leave_some(ptr %s, ptr %cur, ptr %chunk) nounwind noinline {
entry:
  %l = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool_places)
  %newest = getelementptr %wyve.pool, ptr %s, i64 0, i32 2
  %first = load ptr, ptr %newest
  br label %each
each:
  %link = phi ptr [ %l, %entry ], [ %p, %outside ], [ %link, %free ]
  %p = load ptr, ptr %link
  %none = icmp eq ptr %p, null
  br i1 %none, label %done, label %ask
ask:
  %p.chunk = getelementptr %wyve.place, ptr %p, i64 0, i32 2
  %p.pos = getelementptr %wyve.place, ptr %p, i64 0, i32 3
  %c = load ptr, ptr %p.chunk
  %pos = load ptr, ptr %p.pos
  %goes = icmp eq ptr %pos, null
  br i1 %goes, label %outside, label %stays
outside:
  ; its array belongs to a pool further outside, as if it had been made there just before this one opened
  %just = getelementptr i8, ptr %cur, i64 -1
  store ptr %just, ptr %p.pos
  store ptr %chunk, ptr %p.chunk
  br label %each
stays:
  %same = icmp eq ptr %c, %chunk
  br i1 %same, label %here, label %look
here:
  %inside = icmp uge ptr %pos, %cur
  br i1 %inside, label %free, label %done
look:
  ; in a chunk that came after the mark, or in one before it?
  %q = phi ptr [ %first, %stays ], [ %before, %next ]
  %at = icmp eq ptr %q, %chunk
  br i1 %at, label %done, label %is
is:
  %it = icmp eq ptr %q, %c
  br i1 %it, label %free, label %next
next:
  %before = load ptr, ptr %q
  %end = icmp eq ptr %before, null
  br i1 %end, label %done, label %look
free:
  %more = load ptr, ptr %p
  store ptr %more, ptr %link
  call void @wyve_pool_place_back(ptr %p)
  br label %each
done:
  ret void
}

; An array from outside that got its place in the pool that is about to close: the place stays, and nothing is copied. NO if it has none.
define weak_odr hidden i1 @wyve_pool_place_out(ptr %now) nounwind noinline cold {
entry:
  %l = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool_places)
  br label %each
each:
  %link = phi ptr [ %l, %entry ], [ %p, %other ]
  %p = load ptr, ptr %link
  %none = icmp eq ptr %p, null
  br i1 %none, label %no, label %is
is:
  %a = getelementptr i8, ptr %p, i64 64
  %it = icmp eq ptr %a, %now
  br i1 %it, label %yes, label %other
other:
  br label %each
yes:
  %p.pos = getelementptr %wyve.place, ptr %p, i64 0, i32 3
  store ptr null, ptr %p.pos
  ret i1 true
no:
  ret i1 false
}

