
; The same without the mark, one number after the other: for tests on processors that have none.
define internal i64 @wyve_packed_tall_WHERE(ptr nocapture readonly %x, i64 %k, i64 %n) nounwind alwaysinline {
start:
  br label %head
head:
  %i = phi i64 [ 0, %start ], [ %i2, %next ]
  %s = phi i64 [ 4611686018427387904, %start ], [ %t, %next ]
  %o = phi i64 [ 0, %start ], [ %p, %next ]
  %on = icmp ult i64 %i, %n
  br i1 %on, label %next, label %done
next:
  %q = getelementptr inbounds i64, ptr %x, i64 %i
  %v = load i64, ptr %q, align 8
  %is = icmp WHERE i64 %v, %k
  %u = select i1 %is, i64 %v, i64 0
  %t = add i64 %s, %u
  %w = add i64 %v, 2147483648
  %p = or i64 %o, %w
  %i2 = add i64 %i, 1
  br label %head
done:
  %k.up = add i64 %k, 2147483648
  %both = or i64 %o, %k.up
  %large = icmp uge i64 %both, 4294967296
  %z = select i1 %large, i64 -9223372036854775808, i64 %s
  ret i64 %z
}
