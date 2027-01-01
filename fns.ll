define i64 @four0(ptr %o, ptr nocapture readonly %x, i64 %n) nounwind noinline {
start:
  %t = alloca [4 x [256 x i16]], align 16
  %o.end = getelementptr inbounds i32, ptr %o, i64 256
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
  %e.at = getelementptr inbounds i16, ptr %t, i64 %e
  store i16 0, ptr %e.at, align 2
  %e.next = add nuw nsw i64 %e, 1
  %e.on = icmp ult i64 %e.next, 1024
  br i1 %e.on, label %empty, label %first
first:
  %any = icmp ne i64 %eights, 0
  br i1 %any, label %count, label %rest
count:
  %i = phi i64 [ 0, %first ], [ %i.next, %count ]
  %p = getelementptr inbounds i8, ptr %y, i64 %i
  %q0 = getelementptr inbounds i8, ptr %p, i64 0
  %b0 = load i8, ptr %q0, align 1
  %s0 = lshr i8 %b0, 0
  %k0 = zext i8 %s0 to i64
  %a0 = getelementptr inbounds [4 x [256 x i16]], ptr %t, i64 0, i64 0, i64 %k0
  %v0 = load i16, ptr %a0, align 2
  %w0 = add i16 %v0, 1
  store i16 %w0, ptr %a0, align 2
  %q1 = getelementptr inbounds i8, ptr %p, i64 1
  %b1 = load i8, ptr %q1, align 1
  %s1 = lshr i8 %b1, 0
  %k1 = zext i8 %s1 to i64
  %a1 = getelementptr inbounds [4 x [256 x i16]], ptr %t, i64 0, i64 1, i64 %k1
  %v1 = load i16, ptr %a1, align 2
  %w1 = add i16 %v1, 1
  store i16 %w1, ptr %a1, align 2
  %q2 = getelementptr inbounds i8, ptr %p, i64 2
  %b2 = load i8, ptr %q2, align 1
  %s2 = lshr i8 %b2, 0
  %k2 = zext i8 %s2 to i64
  %a2 = getelementptr inbounds [4 x [256 x i16]], ptr %t, i64 0, i64 2, i64 %k2
  %v2 = load i16, ptr %a2, align 2
  %w2 = add i16 %v2, 1
  store i16 %w2, ptr %a2, align 2
  %q3 = getelementptr inbounds i8, ptr %p, i64 3
  %b3 = load i8, ptr %q3, align 1
  %s3 = lshr i8 %b3, 0
  %k3 = zext i8 %s3 to i64
  %a3 = getelementptr inbounds [4 x [256 x i16]], ptr %t, i64 0, i64 3, i64 %k3
  %v3 = load i16, ptr %a3, align 2
  %w3 = add i16 %v3, 1
  store i16 %w3, ptr %a3, align 2
  %q4 = getelementptr inbounds i8, ptr %p, i64 4
  %b4 = load i8, ptr %q4, align 1
  %s4 = lshr i8 %b4, 0
  %k4 = zext i8 %s4 to i64
  %a4 = getelementptr inbounds [4 x [256 x i16]], ptr %t, i64 0, i64 0, i64 %k4
  %v4 = load i16, ptr %a4, align 2
  %w4 = add i16 %v4, 1
  store i16 %w4, ptr %a4, align 2
  %q5 = getelementptr inbounds i8, ptr %p, i64 5
  %b5 = load i8, ptr %q5, align 1
  %s5 = lshr i8 %b5, 0
  %k5 = zext i8 %s5 to i64
  %a5 = getelementptr inbounds [4 x [256 x i16]], ptr %t, i64 0, i64 1, i64 %k5
  %v5 = load i16, ptr %a5, align 2
  %w5 = add i16 %v5, 1
  store i16 %w5, ptr %a5, align 2
  %q6 = getelementptr inbounds i8, ptr %p, i64 6
  %b6 = load i8, ptr %q6, align 1
  %s6 = lshr i8 %b6, 0
  %k6 = zext i8 %s6 to i64
  %a6 = getelementptr inbounds [4 x [256 x i16]], ptr %t, i64 0, i64 2, i64 %k6
  %v6 = load i16, ptr %a6, align 2
  %w6 = add i16 %v6, 1
  store i16 %w6, ptr %a6, align 2
  %q7 = getelementptr inbounds i8, ptr %p, i64 7
  %b7 = load i8, ptr %q7, align 1
  %s7 = lshr i8 %b7, 0
  %k7 = zext i8 %s7 to i64
  %a7 = getelementptr inbounds [4 x [256 x i16]], ptr %t, i64 0, i64 3, i64 %k7
  %v7 = load i16, ptr %a7, align 2
  %w7 = add i16 %v7, 1
  store i16 %w7, ptr %a7, align 2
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
  %r.s = lshr i8 %r.b, 0
  %r.k = zext i8 %r.s to i64
  %r.t = and i64 %r, 3
  %r.a = getelementptr inbounds [4 x [256 x i16]], ptr %t, i64 0, i64 %r.t, i64 %r.k
  %r.v = load i16, ptr %r.a, align 2
  %r.w = add i16 %r.v, 1
  store i16 %r.w, ptr %r.a, align 2
  %r.next = add nuw nsw i64 %r, 1
  %r.on = icmp ult i64 %r.next, %many
  br i1 %r.on, label %one, label %fits.first
fits.first:
  br label %fits
fits:
  %f = phi i64 [ 0, %fits.first ], [ %f.next, %fits ]
  %bad = phi i1 [ false, %fits.first ], [ %bad.next, %fits ]
  %f0 = getelementptr inbounds [4 x [256 x i16]], ptr %t, i64 0, i64 0, i64 %f
  %f1 = getelementptr inbounds [4 x [256 x i16]], ptr %t, i64 0, i64 1, i64 %f
  %f2 = getelementptr inbounds [4 x [256 x i16]], ptr %t, i64 0, i64 2, i64 %f
  %f3 = getelementptr inbounds [4 x [256 x i16]], ptr %t, i64 0, i64 3, i64 %f
  %g0 = load i16, ptr %f0, align 2
  %g1 = load i16, ptr %f1, align 2
  %g2 = load i16, ptr %f2, align 2
  %g3 = load i16, ptr %f3, align 2
  %g01 = add i16 %g0, %g1
  %g23 = add i16 %g2, %g3
  %sum = add i16 %g01, %g23
  store i16 %sum, ptr %f0, align 2
  %more = zext i16 %sum to i32
  %o.at = getelementptr inbounds i32, ptr %o, i64 %f
  %was = load i32, ptr %o.at, align 4
  %now = add i32 %was, %more
  %not = icmp slt i32 %now, %was
  %bad.next = or i1 %bad, %not
  %f.next = add nuw nsw i64 %f, 1
  %f.on = icmp ult i64 %f.next, 256
  br i1 %f.on, label %fits, label %asked
asked:
  br i1 %bad.next, label %full, label %gives
full:
  ret i64 %from
gives:
  br label %adding
adding:
  %h = phi i64 [ 0, %gives ], [ %h.next, %adding ]
  %h0 = getelementptr inbounds [4 x [256 x i16]], ptr %t, i64 0, i64 0, i64 %h
  %h.sum = load i16, ptr %h0, align 2
  %h.more = zext i16 %h.sum to i32
  %h.at = getelementptr inbounds i32, ptr %o, i64 %h
  %h.was = load i32, ptr %h.at, align 4
  %h.now = add i32 %h.was, %h.more
  store i32 %h.now, ptr %h.at, align 4
  %h.next = add nuw nsw i64 %h, 1
  %h.on = icmp ult i64 %h.next, 256
  br i1 %h.on, label %adding, label %give
give:
  %on = icmp ult i64 %to, %n
  br i1 %on, label %part, label %done
done:
  ret i64 %n
}
define i64 @four3(ptr %o, ptr nocapture readonly %x, i64 %n) nounwind noinline {
start:
  %t = alloca [4 x [32 x i16]], align 16
  %o.end = getelementptr inbounds i32, ptr %o, i64 32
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
  %e.at = getelementptr inbounds i16, ptr %t, i64 %e
  store i16 0, ptr %e.at, align 2
  %e.next = add nuw nsw i64 %e, 1
  %e.on = icmp ult i64 %e.next, 128
  br i1 %e.on, label %empty, label %first
first:
  %any = icmp ne i64 %eights, 0
  br i1 %any, label %count, label %rest
count:
  %i = phi i64 [ 0, %first ], [ %i.next, %count ]
  %p = getelementptr inbounds i8, ptr %y, i64 %i
  %q0 = getelementptr inbounds i8, ptr %p, i64 0
  %b0 = load i8, ptr %q0, align 1
  %s0 = lshr i8 %b0, 3
  %k0 = zext i8 %s0 to i64
  %a0 = getelementptr inbounds [4 x [32 x i16]], ptr %t, i64 0, i64 0, i64 %k0
  %v0 = load i16, ptr %a0, align 2
  %w0 = add i16 %v0, 1
  store i16 %w0, ptr %a0, align 2
  %q1 = getelementptr inbounds i8, ptr %p, i64 1
  %b1 = load i8, ptr %q1, align 1
  %s1 = lshr i8 %b1, 3
  %k1 = zext i8 %s1 to i64
  %a1 = getelementptr inbounds [4 x [32 x i16]], ptr %t, i64 0, i64 1, i64 %k1
  %v1 = load i16, ptr %a1, align 2
  %w1 = add i16 %v1, 1
  store i16 %w1, ptr %a1, align 2
  %q2 = getelementptr inbounds i8, ptr %p, i64 2
  %b2 = load i8, ptr %q2, align 1
  %s2 = lshr i8 %b2, 3
  %k2 = zext i8 %s2 to i64
  %a2 = getelementptr inbounds [4 x [32 x i16]], ptr %t, i64 0, i64 2, i64 %k2
  %v2 = load i16, ptr %a2, align 2
  %w2 = add i16 %v2, 1
  store i16 %w2, ptr %a2, align 2
  %q3 = getelementptr inbounds i8, ptr %p, i64 3
  %b3 = load i8, ptr %q3, align 1
  %s3 = lshr i8 %b3, 3
  %k3 = zext i8 %s3 to i64
  %a3 = getelementptr inbounds [4 x [32 x i16]], ptr %t, i64 0, i64 3, i64 %k3
  %v3 = load i16, ptr %a3, align 2
  %w3 = add i16 %v3, 1
  store i16 %w3, ptr %a3, align 2
  %q4 = getelementptr inbounds i8, ptr %p, i64 4
  %b4 = load i8, ptr %q4, align 1
  %s4 = lshr i8 %b4, 3
  %k4 = zext i8 %s4 to i64
  %a4 = getelementptr inbounds [4 x [32 x i16]], ptr %t, i64 0, i64 0, i64 %k4
  %v4 = load i16, ptr %a4, align 2
  %w4 = add i16 %v4, 1
  store i16 %w4, ptr %a4, align 2
  %q5 = getelementptr inbounds i8, ptr %p, i64 5
  %b5 = load i8, ptr %q5, align 1
  %s5 = lshr i8 %b5, 3
  %k5 = zext i8 %s5 to i64
  %a5 = getelementptr inbounds [4 x [32 x i16]], ptr %t, i64 0, i64 1, i64 %k5
  %v5 = load i16, ptr %a5, align 2
  %w5 = add i16 %v5, 1
  store i16 %w5, ptr %a5, align 2
  %q6 = getelementptr inbounds i8, ptr %p, i64 6
  %b6 = load i8, ptr %q6, align 1
  %s6 = lshr i8 %b6, 3
  %k6 = zext i8 %s6 to i64
  %a6 = getelementptr inbounds [4 x [32 x i16]], ptr %t, i64 0, i64 2, i64 %k6
  %v6 = load i16, ptr %a6, align 2
  %w6 = add i16 %v6, 1
  store i16 %w6, ptr %a6, align 2
  %q7 = getelementptr inbounds i8, ptr %p, i64 7
  %b7 = load i8, ptr %q7, align 1
  %s7 = lshr i8 %b7, 3
  %k7 = zext i8 %s7 to i64
  %a7 = getelementptr inbounds [4 x [32 x i16]], ptr %t, i64 0, i64 3, i64 %k7
  %v7 = load i16, ptr %a7, align 2
  %w7 = add i16 %v7, 1
  store i16 %w7, ptr %a7, align 2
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
  %r.s = lshr i8 %r.b, 3
  %r.k = zext i8 %r.s to i64
  %r.t = and i64 %r, 3
  %r.a = getelementptr inbounds [4 x [32 x i16]], ptr %t, i64 0, i64 %r.t, i64 %r.k
  %r.v = load i16, ptr %r.a, align 2
  %r.w = add i16 %r.v, 1
  store i16 %r.w, ptr %r.a, align 2
  %r.next = add nuw nsw i64 %r, 1
  %r.on = icmp ult i64 %r.next, %many
  br i1 %r.on, label %one, label %fits.first
fits.first:
  br label %fits
fits:
  %f = phi i64 [ 0, %fits.first ], [ %f.next, %fits ]
  %bad = phi i1 [ false, %fits.first ], [ %bad.next, %fits ]
  %f0 = getelementptr inbounds [4 x [32 x i16]], ptr %t, i64 0, i64 0, i64 %f
  %f1 = getelementptr inbounds [4 x [32 x i16]], ptr %t, i64 0, i64 1, i64 %f
  %f2 = getelementptr inbounds [4 x [32 x i16]], ptr %t, i64 0, i64 2, i64 %f
  %f3 = getelementptr inbounds [4 x [32 x i16]], ptr %t, i64 0, i64 3, i64 %f
  %g0 = load i16, ptr %f0, align 2
  %g1 = load i16, ptr %f1, align 2
  %g2 = load i16, ptr %f2, align 2
  %g3 = load i16, ptr %f3, align 2
  %g01 = add i16 %g0, %g1
  %g23 = add i16 %g2, %g3
  %sum = add i16 %g01, %g23
  store i16 %sum, ptr %f0, align 2
  %more = zext i16 %sum to i32
  %o.at = getelementptr inbounds i32, ptr %o, i64 %f
  %was = load i32, ptr %o.at, align 4
  %now = add i32 %was, %more
  %not = icmp slt i32 %now, %was
  %bad.next = or i1 %bad, %not
  %f.next = add nuw nsw i64 %f, 1
  %f.on = icmp ult i64 %f.next, 32
  br i1 %f.on, label %fits, label %asked
asked:
  br i1 %bad.next, label %full, label %gives
full:
  ret i64 %from
gives:
  br label %adding
adding:
  %h = phi i64 [ 0, %gives ], [ %h.next, %adding ]
  %h0 = getelementptr inbounds [4 x [32 x i16]], ptr %t, i64 0, i64 0, i64 %h
  %h.sum = load i16, ptr %h0, align 2
  %h.more = zext i16 %h.sum to i32
  %h.at = getelementptr inbounds i32, ptr %o, i64 %h
  %h.was = load i32, ptr %h.at, align 4
  %h.now = add i32 %h.was, %h.more
  store i32 %h.now, ptr %h.at, align 4
  %h.next = add nuw nsw i64 %h, 1
  %h.on = icmp ult i64 %h.next, 32
  br i1 %h.on, label %adding, label %give
give:
  %on = icmp ult i64 %to, %n
  br i1 %on, label %part, label %done
done:
  ret i64 %n
}
define i64 @eight0(ptr %o, ptr nocapture readonly %x, i64 %n) nounwind noinline {
start:
  %t = alloca [8 x [256 x i16]], align 16
  %o.end = getelementptr inbounds i32, ptr %o, i64 256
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
  %e.at = getelementptr inbounds i16, ptr %t, i64 %e
  store i16 0, ptr %e.at, align 2
  %e.next = add nuw nsw i64 %e, 1
  %e.on = icmp ult i64 %e.next, 2048
  br i1 %e.on, label %empty, label %first
first:
  %any = icmp ne i64 %eights, 0
  br i1 %any, label %count, label %rest
count:
  %i = phi i64 [ 0, %first ], [ %i.next, %count ]
  %p = getelementptr inbounds i8, ptr %y, i64 %i
  %q0 = getelementptr inbounds i8, ptr %p, i64 0
  %b0 = load i8, ptr %q0, align 1
  %s0 = lshr i8 %b0, 0
  %k0 = zext i8 %s0 to i64
  %a0 = getelementptr inbounds [8 x [256 x i16]], ptr %t, i64 0, i64 0, i64 %k0
  %v0 = load i16, ptr %a0, align 2
  %w0 = add i16 %v0, 1
  store i16 %w0, ptr %a0, align 2
  %q1 = getelementptr inbounds i8, ptr %p, i64 1
  %b1 = load i8, ptr %q1, align 1
  %s1 = lshr i8 %b1, 0
  %k1 = zext i8 %s1 to i64
  %a1 = getelementptr inbounds [8 x [256 x i16]], ptr %t, i64 0, i64 1, i64 %k1
  %v1 = load i16, ptr %a1, align 2
  %w1 = add i16 %v1, 1
  store i16 %w1, ptr %a1, align 2
  %q2 = getelementptr inbounds i8, ptr %p, i64 2
  %b2 = load i8, ptr %q2, align 1
  %s2 = lshr i8 %b2, 0
  %k2 = zext i8 %s2 to i64
  %a2 = getelementptr inbounds [8 x [256 x i16]], ptr %t, i64 0, i64 2, i64 %k2
  %v2 = load i16, ptr %a2, align 2
  %w2 = add i16 %v2, 1
  store i16 %w2, ptr %a2, align 2
  %q3 = getelementptr inbounds i8, ptr %p, i64 3
  %b3 = load i8, ptr %q3, align 1
  %s3 = lshr i8 %b3, 0
  %k3 = zext i8 %s3 to i64
  %a3 = getelementptr inbounds [8 x [256 x i16]], ptr %t, i64 0, i64 3, i64 %k3
  %v3 = load i16, ptr %a3, align 2
  %w3 = add i16 %v3, 1
  store i16 %w3, ptr %a3, align 2
  %q4 = getelementptr inbounds i8, ptr %p, i64 4
  %b4 = load i8, ptr %q4, align 1
  %s4 = lshr i8 %b4, 0
  %k4 = zext i8 %s4 to i64
  %a4 = getelementptr inbounds [8 x [256 x i16]], ptr %t, i64 0, i64 4, i64 %k4
  %v4 = load i16, ptr %a4, align 2
  %w4 = add i16 %v4, 1
  store i16 %w4, ptr %a4, align 2
  %q5 = getelementptr inbounds i8, ptr %p, i64 5
  %b5 = load i8, ptr %q5, align 1
  %s5 = lshr i8 %b5, 0
  %k5 = zext i8 %s5 to i64
  %a5 = getelementptr inbounds [8 x [256 x i16]], ptr %t, i64 0, i64 5, i64 %k5
  %v5 = load i16, ptr %a5, align 2
  %w5 = add i16 %v5, 1
  store i16 %w5, ptr %a5, align 2
  %q6 = getelementptr inbounds i8, ptr %p, i64 6
  %b6 = load i8, ptr %q6, align 1
  %s6 = lshr i8 %b6, 0
  %k6 = zext i8 %s6 to i64
  %a6 = getelementptr inbounds [8 x [256 x i16]], ptr %t, i64 0, i64 6, i64 %k6
  %v6 = load i16, ptr %a6, align 2
  %w6 = add i16 %v6, 1
  store i16 %w6, ptr %a6, align 2
  %q7 = getelementptr inbounds i8, ptr %p, i64 7
  %b7 = load i8, ptr %q7, align 1
  %s7 = lshr i8 %b7, 0
  %k7 = zext i8 %s7 to i64
  %a7 = getelementptr inbounds [8 x [256 x i16]], ptr %t, i64 0, i64 7, i64 %k7
  %v7 = load i16, ptr %a7, align 2
  %w7 = add i16 %v7, 1
  store i16 %w7, ptr %a7, align 2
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
  %r.s = lshr i8 %r.b, 0
  %r.k = zext i8 %r.s to i64
  %r.t = and i64 %r, 7
  %r.a = getelementptr inbounds [8 x [256 x i16]], ptr %t, i64 0, i64 %r.t, i64 %r.k
  %r.v = load i16, ptr %r.a, align 2
  %r.w = add i16 %r.v, 1
  store i16 %r.w, ptr %r.a, align 2
  %r.next = add nuw nsw i64 %r, 1
  %r.on = icmp ult i64 %r.next, %many
  br i1 %r.on, label %one, label %fits.first
fits.first:
  br label %fits
fits:
  %f = phi i64 [ 0, %fits.first ], [ %f.next, %fits ]
  %bad = phi i1 [ false, %fits.first ], [ %bad.next, %fits ]
  %f0 = getelementptr inbounds [8 x [256 x i16]], ptr %t, i64 0, i64 0, i64 %f
  %f1 = getelementptr inbounds [8 x [256 x i16]], ptr %t, i64 0, i64 1, i64 %f
  %f2 = getelementptr inbounds [8 x [256 x i16]], ptr %t, i64 0, i64 2, i64 %f
  %f3 = getelementptr inbounds [8 x [256 x i16]], ptr %t, i64 0, i64 3, i64 %f
  %f4 = getelementptr inbounds [8 x [256 x i16]], ptr %t, i64 0, i64 4, i64 %f
  %f5 = getelementptr inbounds [8 x [256 x i16]], ptr %t, i64 0, i64 5, i64 %f
  %f6 = getelementptr inbounds [8 x [256 x i16]], ptr %t, i64 0, i64 6, i64 %f
  %f7 = getelementptr inbounds [8 x [256 x i16]], ptr %t, i64 0, i64 7, i64 %f
  %g0 = load i16, ptr %f0, align 2
  %g1 = load i16, ptr %f1, align 2
  %g2 = load i16, ptr %f2, align 2
  %g3 = load i16, ptr %f3, align 2
  %g4 = load i16, ptr %f4, align 2
  %g5 = load i16, ptr %f5, align 2
  %g6 = load i16, ptr %f6, align 2
  %g7 = load i16, ptr %f7, align 2
  %g01 = add i16 %g0, %g1
  %g23 = add i16 %g2, %g3
  %g45 = add i16 %g4, %g5
  %g67 = add i16 %g6, %g7
  %ga = add i16 %g01, %g23
  %gb = add i16 %g45, %g67
  %sum = add i16 %ga, %gb
  store i16 %sum, ptr %f0, align 2
  %more = zext i16 %sum to i32
  %o.at = getelementptr inbounds i32, ptr %o, i64 %f
  %was = load i32, ptr %o.at, align 4
  %now = add i32 %was, %more
  %not = icmp slt i32 %now, %was
  %bad.next = or i1 %bad, %not
  %f.next = add nuw nsw i64 %f, 1
  %f.on = icmp ult i64 %f.next, 256
  br i1 %f.on, label %fits, label %asked
asked:
  br i1 %bad.next, label %full, label %gives
full:
  ret i64 %from
gives:
  br label %adding
adding:
  %h = phi i64 [ 0, %gives ], [ %h.next, %adding ]
  %h0 = getelementptr inbounds [8 x [256 x i16]], ptr %t, i64 0, i64 0, i64 %h
  %h.sum = load i16, ptr %h0, align 2
  %h.more = zext i16 %h.sum to i32
  %h.at = getelementptr inbounds i32, ptr %o, i64 %h
  %h.was = load i32, ptr %h.at, align 4
  %h.now = add i32 %h.was, %h.more
  store i32 %h.now, ptr %h.at, align 4
  %h.next = add nuw nsw i64 %h, 1
  %h.on = icmp ult i64 %h.next, 256
  br i1 %h.on, label %adding, label %give
give:
  %on = icmp ult i64 %to, %n
  br i1 %on, label %part, label %done
done:
  ret i64 %n
}
define i64 @eight3(ptr %o, ptr nocapture readonly %x, i64 %n) nounwind noinline {
start:
  %t = alloca [8 x [32 x i16]], align 16
  %o.end = getelementptr inbounds i32, ptr %o, i64 32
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
  %e.at = getelementptr inbounds i16, ptr %t, i64 %e
  store i16 0, ptr %e.at, align 2
  %e.next = add nuw nsw i64 %e, 1
  %e.on = icmp ult i64 %e.next, 256
  br i1 %e.on, label %empty, label %first
first:
  %any = icmp ne i64 %eights, 0
  br i1 %any, label %count, label %rest
count:
  %i = phi i64 [ 0, %first ], [ %i.next, %count ]
  %p = getelementptr inbounds i8, ptr %y, i64 %i
  %q0 = getelementptr inbounds i8, ptr %p, i64 0
  %b0 = load i8, ptr %q0, align 1
  %s0 = lshr i8 %b0, 3
  %k0 = zext i8 %s0 to i64
  %a0 = getelementptr inbounds [8 x [32 x i16]], ptr %t, i64 0, i64 0, i64 %k0
  %v0 = load i16, ptr %a0, align 2
  %w0 = add i16 %v0, 1
  store i16 %w0, ptr %a0, align 2
  %q1 = getelementptr inbounds i8, ptr %p, i64 1
  %b1 = load i8, ptr %q1, align 1
  %s1 = lshr i8 %b1, 3
  %k1 = zext i8 %s1 to i64
  %a1 = getelementptr inbounds [8 x [32 x i16]], ptr %t, i64 0, i64 1, i64 %k1
  %v1 = load i16, ptr %a1, align 2
  %w1 = add i16 %v1, 1
  store i16 %w1, ptr %a1, align 2
  %q2 = getelementptr inbounds i8, ptr %p, i64 2
  %b2 = load i8, ptr %q2, align 1
  %s2 = lshr i8 %b2, 3
  %k2 = zext i8 %s2 to i64
  %a2 = getelementptr inbounds [8 x [32 x i16]], ptr %t, i64 0, i64 2, i64 %k2
  %v2 = load i16, ptr %a2, align 2
  %w2 = add i16 %v2, 1
  store i16 %w2, ptr %a2, align 2
  %q3 = getelementptr inbounds i8, ptr %p, i64 3
  %b3 = load i8, ptr %q3, align 1
  %s3 = lshr i8 %b3, 3
  %k3 = zext i8 %s3 to i64
  %a3 = getelementptr inbounds [8 x [32 x i16]], ptr %t, i64 0, i64 3, i64 %k3
  %v3 = load i16, ptr %a3, align 2
  %w3 = add i16 %v3, 1
  store i16 %w3, ptr %a3, align 2
  %q4 = getelementptr inbounds i8, ptr %p, i64 4
  %b4 = load i8, ptr %q4, align 1
  %s4 = lshr i8 %b4, 3
  %k4 = zext i8 %s4 to i64
  %a4 = getelementptr inbounds [8 x [32 x i16]], ptr %t, i64 0, i64 4, i64 %k4
  %v4 = load i16, ptr %a4, align 2
  %w4 = add i16 %v4, 1
  store i16 %w4, ptr %a4, align 2
  %q5 = getelementptr inbounds i8, ptr %p, i64 5
  %b5 = load i8, ptr %q5, align 1
  %s5 = lshr i8 %b5, 3
  %k5 = zext i8 %s5 to i64
  %a5 = getelementptr inbounds [8 x [32 x i16]], ptr %t, i64 0, i64 5, i64 %k5
  %v5 = load i16, ptr %a5, align 2
  %w5 = add i16 %v5, 1
  store i16 %w5, ptr %a5, align 2
  %q6 = getelementptr inbounds i8, ptr %p, i64 6
  %b6 = load i8, ptr %q6, align 1
  %s6 = lshr i8 %b6, 3
  %k6 = zext i8 %s6 to i64
  %a6 = getelementptr inbounds [8 x [32 x i16]], ptr %t, i64 0, i64 6, i64 %k6
  %v6 = load i16, ptr %a6, align 2
  %w6 = add i16 %v6, 1
  store i16 %w6, ptr %a6, align 2
  %q7 = getelementptr inbounds i8, ptr %p, i64 7
  %b7 = load i8, ptr %q7, align 1
  %s7 = lshr i8 %b7, 3
  %k7 = zext i8 %s7 to i64
  %a7 = getelementptr inbounds [8 x [32 x i16]], ptr %t, i64 0, i64 7, i64 %k7
  %v7 = load i16, ptr %a7, align 2
  %w7 = add i16 %v7, 1
  store i16 %w7, ptr %a7, align 2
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
  %r.s = lshr i8 %r.b, 3
  %r.k = zext i8 %r.s to i64
  %r.t = and i64 %r, 7
  %r.a = getelementptr inbounds [8 x [32 x i16]], ptr %t, i64 0, i64 %r.t, i64 %r.k
  %r.v = load i16, ptr %r.a, align 2
  %r.w = add i16 %r.v, 1
  store i16 %r.w, ptr %r.a, align 2
  %r.next = add nuw nsw i64 %r, 1
  %r.on = icmp ult i64 %r.next, %many
  br i1 %r.on, label %one, label %fits.first
fits.first:
  br label %fits
fits:
  %f = phi i64 [ 0, %fits.first ], [ %f.next, %fits ]
  %bad = phi i1 [ false, %fits.first ], [ %bad.next, %fits ]
  %f0 = getelementptr inbounds [8 x [32 x i16]], ptr %t, i64 0, i64 0, i64 %f
  %f1 = getelementptr inbounds [8 x [32 x i16]], ptr %t, i64 0, i64 1, i64 %f
  %f2 = getelementptr inbounds [8 x [32 x i16]], ptr %t, i64 0, i64 2, i64 %f
  %f3 = getelementptr inbounds [8 x [32 x i16]], ptr %t, i64 0, i64 3, i64 %f
  %f4 = getelementptr inbounds [8 x [32 x i16]], ptr %t, i64 0, i64 4, i64 %f
  %f5 = getelementptr inbounds [8 x [32 x i16]], ptr %t, i64 0, i64 5, i64 %f
  %f6 = getelementptr inbounds [8 x [32 x i16]], ptr %t, i64 0, i64 6, i64 %f
  %f7 = getelementptr inbounds [8 x [32 x i16]], ptr %t, i64 0, i64 7, i64 %f
  %g0 = load i16, ptr %f0, align 2
  %g1 = load i16, ptr %f1, align 2
  %g2 = load i16, ptr %f2, align 2
  %g3 = load i16, ptr %f3, align 2
  %g4 = load i16, ptr %f4, align 2
  %g5 = load i16, ptr %f5, align 2
  %g6 = load i16, ptr %f6, align 2
  %g7 = load i16, ptr %f7, align 2
  %g01 = add i16 %g0, %g1
  %g23 = add i16 %g2, %g3
  %g45 = add i16 %g4, %g5
  %g67 = add i16 %g6, %g7
  %ga = add i16 %g01, %g23
  %gb = add i16 %g45, %g67
  %sum = add i16 %ga, %gb
  store i16 %sum, ptr %f0, align 2
  %more = zext i16 %sum to i32
  %o.at = getelementptr inbounds i32, ptr %o, i64 %f
  %was = load i32, ptr %o.at, align 4
  %now = add i32 %was, %more
  %not = icmp slt i32 %now, %was
  %bad.next = or i1 %bad, %not
  %f.next = add nuw nsw i64 %f, 1
  %f.on = icmp ult i64 %f.next, 32
  br i1 %f.on, label %fits, label %asked
asked:
  br i1 %bad.next, label %full, label %gives
full:
  ret i64 %from
gives:
  br label %adding
adding:
  %h = phi i64 [ 0, %gives ], [ %h.next, %adding ]
  %h0 = getelementptr inbounds [8 x [32 x i16]], ptr %t, i64 0, i64 0, i64 %h
  %h.sum = load i16, ptr %h0, align 2
  %h.more = zext i16 %h.sum to i32
  %h.at = getelementptr inbounds i32, ptr %o, i64 %h
  %h.was = load i32, ptr %h.at, align 4
  %h.now = add i32 %h.was, %h.more
  store i32 %h.now, ptr %h.at, align 4
  %h.next = add nuw nsw i64 %h, 1
  %h.on = icmp ult i64 %h.next, 32
  br i1 %h.on, label %adding, label %give
give:
  %on = icmp ult i64 %to, %n
  br i1 %on, label %part, label %done
done:
  ret i64 %n
}
declare i64 @llvm.umin.i64(i64, i64)
