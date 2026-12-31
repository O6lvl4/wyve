
; The same without the mark, one product after the other, for factors from -2^16 to 2^16: for tests on processors that have none.
define internal i64 @wyve_packed_tall_dot(ptr nocapture readonly %x, ptr nocapture readonly %y, i64 %n) nounwind alwaysinline {
start:
  br label %head
head:
  %i = phi i64 [ 0, %start ], [ %i2, %next ]
  %s = phi i64 [ 4611686018427387904, %start ], [ %t, %next ]
  %o = phi i64 [ 0, %start ], [ %o2, %next ]
  %on = icmp ult i64 %i, %n
  br i1 %on, label %next, label %done
next:
  %p = getelementptr inbounds i64, ptr %x, i64 %i
  %q = getelementptr inbounds i64, ptr %y, i64 %i
  %v = load i64, ptr %p, align 8
  %w = load i64, ptr %q, align 8
  %vw = mul i64 %v, %w
  %t = add i64 %s, %vw
  %v1 = add i64 %v, 65536
  %w1 = add i64 %w, 65536
  %o1 = or i64 %v1, %w1
  %o2 = or i64 %o, %o1
  %i2 = add i64 %i, 1
  br label %head
done:
  %large = icmp uge i64 %o, 131072
  %z = select i1 %large, i64 -9223372036854775808, i64 %s
  ret i64 %z
}
