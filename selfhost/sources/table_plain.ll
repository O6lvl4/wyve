; The same without the mark, one number after the other: for tests on processors that have none.
define internal i64 @wyve_packed_table(ptr %o, ptr %x, i32 %w32, i32 %step32, i64 %n) nounwind noinline {
start:
  %w = zext i32 %w32 to i64
  %step = zext i32 %step32 to i64
  %some = icmp ne i64 %n, 0
  br i1 %some, label %where, label %none
none:
  ret i64 0
where:
  %rows.less = sub i64 %n, 1
  %last.row = mul i64 %rows.less, %step
  %all = add i64 %last.row, %w
  %x.end = getelementptr inbounds i32, ptr %x, i64 %all
  %o.end = getelementptr inbounds i32, ptr %o, i64 %n
  %before = icmp ule ptr %o.end, %x
  %after = icmp ule ptr %x.end, %o
  %apart = or i1 %before, %after
  br i1 %apart, label %row, label %beside
beside:
  ret i64 2
row:
  %r = phi i64 [ 0, %where ], [ %r.next, %done ]
  %from = mul i64 %r, %step
  %q = getelementptr inbounds i32, ptr %x, i64 %from
  br label %head
head:
  %i = phi i64 [ 0, %row ], [ %i.next, %head ]
  %s = phi i32 [ 0, %row ], [ %t, %head ]
  %l = phi i32 [ 0, %row ], [ %m, %head ]
  %p = getelementptr inbounds i32, ptr %q, i64 %i
  %v = load i32, ptr %p, align 4
  %t = add i32 %s, %v
  %up = add i32 %v, 32768
  %m = or i32 %l, %up
  %i.next = add i64 %i, 1
  %on = icmp ult i64 %i.next, %w
  br i1 %on, label %head, label %done
done:
  %o.at = getelementptr inbounds i32, ptr %o, i64 %r
  store i32 %t, ptr %o.at, align 4
  %r.next = add i64 %r, 1
  %large = icmp uge i32 %m, 65536
  %more = icmp ult i64 %r.next, %n
  %stop = xor i1 %more, true
  %leave = or i1 %large, %stop
  br i1 %leave, label %all.done, label %row
all.done:
  %z = zext i1 %large to i64
  ret i64 %z
}
