
; The same without the mark, one number after the other: for tests on processors that have none.
define internal i64 @wyve_packed_tall(ptr nocapture readonly %x, i64 %n) nounwind alwaysinline {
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
  %t = add i64 %s, %v
  %w = add i64 %v, 4294967296
  %p = or i64 %o, %w
  %i2 = add i64 %i, 1
  br label %head
done:
  %large = icmp uge i64 %o, 8589934592
  %z = select i1 %large, i64 -9223372036854775808, i64 %s
  ret i64 %z
}
