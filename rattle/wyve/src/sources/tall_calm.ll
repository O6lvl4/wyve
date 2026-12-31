; The sum of n numbers and 4611686018427387904 more, if no sum on the way was far from 0, and else 9223372036854775808. There are 16 sums, of every 16th number, and one of what is left
; over. Each begins with 144115188075855872, and is below twice that and not below 0 after each number: then its numbers were never further from 0 than 144115188075855872, and so all
; sums together never were what does not fit. To note that takes one instruction for each, where to note how large the numbers are takes two.
; A number that is so large that a sum goes round is seen as well: it would have to come to 2^64 more or less, and no number is that large.
define internal i64 @wyve_packed_tall_calm(ptr nocapture readonly %x, i64 %n) nounwind alwaysinline {
start:
  %many = and i64 %n, -16
  %any = icmp ne i64 %many, 0
  br i1 %any, label %wide, label %joined
wide:
  %i = phi i64 [ 0, %start ], [ %next, %wide ]
  %a = phi <8 x i64> [ <i64 144115188075855872, i64 144115188075855872, i64 144115188075855872, i64 144115188075855872, i64 144115188075855872, i64 144115188075855872, i64 144115188075855872, i64 144115188075855872>, %start ], [ %a2, %wide ]
  %b = phi <8 x i64> [ <i64 144115188075855872, i64 144115188075855872, i64 144115188075855872, i64 144115188075855872, i64 144115188075855872, i64 144115188075855872, i64 144115188075855872, i64 144115188075855872>, %start ], [ %b2, %wide ]
  %m = phi <8 x i64> [ zeroinitializer, %start ], [ %m2, %wide ]
  %j = add nuw i64 %i, 8
  %pa = getelementptr inbounds i64, ptr %x, i64 %i
  %va = load <8 x i64>, ptr %pa, align 8
  %a2 = add <8 x i64> %a, %va
  %pb = getelementptr inbounds i64, ptr %x, i64 %j
  %vb = load <8 x i64>, ptr %pb, align 8
  %b2 = add <8 x i64> %b, %vb
  %m1 = or <8 x i64> %m, %a2
  %m2 = or <8 x i64> %m1, %b2
  %next = add nuw i64 %i, 16
  %more = icmp ult i64 %next, %many
  br i1 %more, label %wide, label %all
all:
  %both = add <8 x i64> %a2, %b2
  %sum = call i64 @llvm.vector.reduce.add.v8i64(<8 x i64> %both)
  %noted = call i64 @llvm.vector.reduce.or.v8i64(<8 x i64> %m2)
  %whole = sub i64 %sum, 2305843009213693952
  br label %joined
joined:
  %s = phi i64 [ 0, %start ], [ %whole, %all ]
  %o = phi i64 [ 0, %start ], [ %noted, %all ]
  %left = icmp ult i64 %many, %n
  br i1 %left, label %one, label %done
one:
  %k = phi i64 [ %many, %joined ], [ %k2, %one ]
  %t = phi i64 [ 144115188075855872, %joined ], [ %t2, %one ]
  %u = phi i64 [ %o, %joined ], [ %u2, %one ]
  %q = getelementptr inbounds i64, ptr %x, i64 %k
  %w = load i64, ptr %q, align 8
  %t2 = add i64 %t, %w
  %u2 = or i64 %u, %t2
  %k2 = add nuw i64 %k, 1
  %on = icmp ult i64 %k2, %n
  br i1 %on, label %one, label %added
added:
  %rest = sub i64 %t2, 144115188075855872
  %with = add i64 %s, %rest
  br label %done
done:
  %z = phi i64 [ %s, %joined ], [ %with, %added ]
  %y = phi i64 [ %o, %joined ], [ %u2, %added ]
  %fits = icmp ult i64 %y, 288230376151711744
  %said = add i64 %z, 4611686018427387904
  %r = select i1 %fits, i64 %said, i64 -9223372036854775808
  ret i64 %r
}
