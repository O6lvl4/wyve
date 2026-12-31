; The sum of n numbers and 2147483648 more, if no sum on the way was far from 0, and else 4294967296. There are 32 sums, of every 32th number, and one of what is left
; over. Each begins with 33554432, and is below twice that and not below 0 after each number: then its numbers were never further from 0 than 33554432, and so all
; sums together never were what does not fit. To note that takes one instruction for each, where to note how large the numbers are takes two.
; A number that is so large that a sum goes round is seen as well: it would have to come to 2^32 more or less, and no number is that large.
define internal i64 @wyve_packed_calm(ptr nocapture readonly %x, i64 %n) nounwind alwaysinline {
start:
  %many = and i64 %n, -32
  %any = icmp ne i64 %many, 0
  br i1 %any, label %wide, label %joined
wide:
  %i = phi i64 [ 0, %start ], [ %next, %wide ]
  %a = phi <16 x i32> [ <i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432>, %start ], [ %a2, %wide ]
  %b = phi <16 x i32> [ <i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432, i32 33554432>, %start ], [ %b2, %wide ]
  %m = phi <16 x i32> [ zeroinitializer, %start ], [ %m2, %wide ]
  %j = add nuw i64 %i, 16
  %pa = getelementptr inbounds i32, ptr %x, i64 %i
  %va = load <16 x i32>, ptr %pa, align 4
  %a2 = add <16 x i32> %a, %va
  %pb = getelementptr inbounds i32, ptr %x, i64 %j
  %vb = load <16 x i32>, ptr %pb, align 4
  %b2 = add <16 x i32> %b, %vb
  %m1 = or <16 x i32> %m, %a2
  %m2 = or <16 x i32> %m1, %b2
  %next = add nuw i64 %i, 32
  %more = icmp ult i64 %next, %many
  br i1 %more, label %wide, label %all
all:
  %both = add <16 x i32> %a2, %b2
  %sum = call i32 @llvm.vector.reduce.add.v16i32(<16 x i32> %both)
  %noted = call i32 @llvm.vector.reduce.or.v16i32(<16 x i32> %m2)
  %whole = sub i32 %sum, 1073741824
  br label %joined
joined:
  %s = phi i32 [ 0, %start ], [ %whole, %all ]
  %o = phi i32 [ 0, %start ], [ %noted, %all ]
  %left = icmp ult i64 %many, %n
  br i1 %left, label %one, label %done
one:
  %k = phi i64 [ %many, %joined ], [ %k2, %one ]
  %t = phi i32 [ 33554432, %joined ], [ %t2, %one ]
  %u = phi i32 [ %o, %joined ], [ %u2, %one ]
  %q = getelementptr inbounds i32, ptr %x, i64 %k
  %w = load i32, ptr %q, align 4
  %t2 = add i32 %t, %w
  %u2 = or i32 %u, %t2
  %k2 = add nuw i64 %k, 1
  %on = icmp ult i64 %k2, %n
  br i1 %on, label %one, label %added
added:
  %rest = sub i32 %t2, 33554432
  %with = add i32 %s, %rest
  br label %done
done:
  %z = phi i32 [ %s, %joined ], [ %with, %added ]
  %y = phi i32 [ %o, %joined ], [ %u2, %added ]
  %fits = icmp ult i32 %y, 67108864
  %long = sext i32 %z to i64
  %said = add i64 %long, 2147483648
  %r = select i1 %fits, i64 %said, i64 4294967296
  ret i64 %r
}
