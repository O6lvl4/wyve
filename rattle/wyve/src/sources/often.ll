; Counts the bytes at %x, without their lowest SHIFT bits, in %o: eight at a time in TABLES tables in turns, as the same value may come again at once, and one table
; would wait for it each time. They are added up after every 65528 bytes, as some have 16 bits for each. Gives how many it has taken, which is fewer where a count
; would not fit, and 0 where the two lie in each other. `Tallies.wyv` writes the lines for STEPS and SUMS.
define internal i64 @wyve_HOW(ptr %o, ptr nocapture readonly %x, i64 %n) nounwind noinline {
start:
  %t = alloca [TABLES x [KEYS x BITS]], align 16
  %o.end = getelementptr inbounds TYPE, ptr %o, i64 KEYS
  %x.end = getelementptr inbounds i8, ptr %x, i64 %n
  %before = icmp ule ptr %o.end, %x
  %after = icmp ule ptr %x.end, %o
  %apart = or i1 %before, %after
  %some = icmp ne i64 %n, 0
  %go = and i1 %apart, %some
  br i1 %go, label %part, label %none
none:
  ret i64 0
part:
  %from = phi i64 [ 0, %start ], [ %to, %give ]
  %left = sub i64 %n, %from
  %many = call i64 @llvm.umin.i64(i64 %left, i64 65528)
  %to = add i64 %from, %many
  %eights = and i64 %many, -8
  %y = getelementptr inbounds i8, ptr %x, i64 %from
  br label %empty
empty:
  %e = phi i64 [ 0, %part ], [ %e.next, %empty ]
  %e.at = getelementptr inbounds BITS, ptr %t, i64 %e
  store BITS 0, ptr %e.at, align 2
  %e.next = add nuw nsw i64 %e, 1
  %e.on = icmp ult i64 %e.next, ALL
  br i1 %e.on, label %empty, label %first
first:
  %any = icmp ne i64 %eights, 0
  br i1 %any, label %count, label %rest
count:
  %i = phi i64 [ 0, %first ], [ %i.next, %count ]
  %p = getelementptr inbounds i8, ptr %y, i64 %i
STEPS
  %i.next = add nuw nsw i64 %i, 8
  %i.on = icmp ult i64 %i.next, %eights
  br i1 %i.on, label %count, label %rest
rest:
  %r.some = icmp ult i64 %eights, %many
  br i1 %r.some, label %one, label %fits.first
one:
  %r = phi i64 [ %eights, %rest ], [ %r.next, %one ]
  %r.p = getelementptr inbounds i8, ptr %y, i64 %r
  %r.b = load i8, ptr %r.p, align 1
  %r.s = lshr i8 %r.b, SHIFT
  %r.k = zext i8 %r.s to i64
  %r.t = and i64 %r, LAST
  %r.a = getelementptr inbounds [TABLES x [KEYS x BITS]], ptr %t, i64 0, i64 %r.t, i64 %r.k
  %r.v = load BITS, ptr %r.a, align 2
  %r.w = add BITS %r.v, 1
  store BITS %r.w, ptr %r.a, align 2
  %r.next = add nuw nsw i64 %r, 1
  %r.on = icmp ult i64 %r.next, %many
  br i1 %r.on, label %one, label %fits.first
fits.first:
  br label %fits
fits:
  %f = phi i64 [ 0, %fits.first ], [ %f.next, %fits ]
  %bad = phi i1 [ false, %fits.first ], [ %bad.next, %fits ]
  %f0 = getelementptr inbounds [TABLES x [KEYS x BITS]], ptr %t, i64 0, i64 0, i64 %f
SUMS
  store BITS %sum, ptr %f0, align 2
  %more = WIDE BITS %sum TO_TYPE
  %o.at = getelementptr inbounds TYPE, ptr %o, i64 %f
  %was = load TYPE, ptr %o.at, align 4
  %now = add TYPE %was, %more
  %not = icmp LESS TYPE %now, %was
  %bad.next = or i1 %bad, %not
  %f.next = add nuw nsw i64 %f, 1
  %f.on = icmp ult i64 %f.next, KEYS
  br i1 %f.on, label %fits, label %asked
asked:
  br i1 %bad.next, label %full, label %gives
full:
  ret i64 %from
gives:
  br label %adding
adding:
  %h = phi i64 [ 0, %gives ], [ %h.next, %adding ]
  %h0 = getelementptr inbounds [TABLES x [KEYS x BITS]], ptr %t, i64 0, i64 0, i64 %h
  %h.sum = load BITS, ptr %h0, align 2
  %h.more = WIDE BITS %h.sum TO_TYPE
  %h.at = getelementptr inbounds TYPE, ptr %o, i64 %h
  %h.was = load TYPE, ptr %h.at, align 4
  %h.now = add TYPE %h.was, %h.more
  store TYPE %h.now, ptr %h.at, align 4
  %h.next = add nuw nsw i64 %h, 1
  %h.on = icmp ult i64 %h.next, KEYS
  br i1 %h.on, label %adding, label %give
give:
  %on = icmp ult i64 %to, %n
  br i1 %on, label %part, label %done
done:
  ret i64 %n
}
