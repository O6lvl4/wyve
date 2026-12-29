
define internal void @wyve_out_copy(ptr noalias %to, ptr %from, i64 %n) nounwind alwaysinline {
  %long = icmp ugt i64 %n, 32
  br i1 %long, label %call, label %w16
call:
  call void @llvm.memcpy.p0.p0.i64(ptr %to, ptr %from, i64 %n, i1 false)
  ret void
w16:
  %w16.c = icmp uge i64 %n, 16
  br i1 %w16.c, label %w16.y, label %w8
w16.y:
  %w16.o = sub i64 %n, 16
  %w16.from = getelementptr i8, ptr %from, i64 %w16.o
  %w16.to = getelementptr i8, ptr %to, i64 %w16.o
  %w16.a = load i128, ptr %from, align 1
  %w16.b = load i128, ptr %w16.from, align 1
  store i128 %w16.a, ptr %to, align 1
  store i128 %w16.b, ptr %w16.to, align 1
  ret void
w8:
  %w8.c = icmp uge i64 %n, 8
  br i1 %w8.c, label %w8.y, label %w4
w8.y:
  %w8.o = sub i64 %n, 8
  %w8.from = getelementptr i8, ptr %from, i64 %w8.o
  %w8.to = getelementptr i8, ptr %to, i64 %w8.o
  %w8.a = load i64, ptr %from, align 1
  %w8.b = load i64, ptr %w8.from, align 1
  store i64 %w8.a, ptr %to, align 1
  store i64 %w8.b, ptr %w8.to, align 1
  ret void
w4:
  %w4.c = icmp uge i64 %n, 4
  br i1 %w4.c, label %w4.y, label %w2
w4.y:
  %w4.o = sub i64 %n, 4
  %w4.from = getelementptr i8, ptr %from, i64 %w4.o
  %w4.to = getelementptr i8, ptr %to, i64 %w4.o
  %w4.a = load i32, ptr %from, align 1
  %w4.b = load i32, ptr %w4.from, align 1
  store i32 %w4.a, ptr %to, align 1
  store i32 %w4.b, ptr %w4.to, align 1
  ret void
w2:
  %w2.c = icmp uge i64 %n, 2
  br i1 %w2.c, label %w2.y, label %w1
w2.y:
  %w2.o = sub i64 %n, 2
  %w2.from = getelementptr i8, ptr %from, i64 %w2.o
  %w2.to = getelementptr i8, ptr %to, i64 %w2.o
  %w2.a = load i16, ptr %from, align 1
  %w2.b = load i16, ptr %w2.from, align 1
  store i16 %w2.a, ptr %to, align 1
  store i16 %w2.b, ptr %w2.to, align 1
  ret void
w1:
  %one = icmp eq i64 %n, 1
  br i1 %one, label %w1.y, label %none
w1.y:
  %byte = load i8, ptr %from
  store i8 %byte, ptr %to
  ret void
none:
  ret void
}

; standard output
@wyve_out_on = weak global i8 0
@wyve_out_used = weak global i64 65536
@wyve_out = weak global [65536 x i8] zeroinitializer, align 16

define weak_odr void @wyve_out_write(ptr %text.bytes, i64 %text.length) nounwind noinline {
.entry:
  br label %.next
.next:
  %.p = phi ptr [ %text.bytes, %.entry ], [ %.p2, %.on ]
  %.n = phi i64 [ %text.length, %.entry ], [ %.n2, %.on ]
  %.done = icmp eq i64 %.n, 0
  br i1 %.done, label %.end, label %.more
.more:
  %.w = call i64 @write(i32 1, ptr %.p, i64 %.n)
  %.ok = icmp sgt i64 %.w, 0
  br i1 %.ok, label %.on, label %.trap
.on:
  %.p2 = getelementptr i8, ptr %.p, i64 %.w
  %.n2 = sub i64 %.n, %.w
  br label %.next
.end:
  ret void
.trap:
  call void @llvm.trap()
  unreachable
}

; empty before it is written: if that traps, it is not tried again
define weak_odr void @wyve_out_flush() nounwind noinline {
  %on = load i8, ptr @wyve_out_on
  %direct = icmp eq i8 %on, 0
  br i1 %direct, label %done, label %some
some:
  %n = load i64, ptr @wyve_out_used
  store i64 0, ptr @wyve_out_used
  call void @wyve_out_write(ptr @wyve_out, i64 %n)
  ret void
done:
  ret void
}

define weak_odr void @wyve_stop() nounwind noinline cold noreturn {
  call void @wyve_out_flush()
  call void @llvm.trap()
  unreachable
}

; there is no room, or nothing is collected
define weak_odr void @wyve_out_full(ptr %text.bytes, i64 %text.length) nounwind noinline cold {
  call void @wyve_out_flush()
  %used = load i64, ptr @wyve_out_used
  %then = add i64 %used, %text.length
  %fits = icmp ule i64 %then, 65536
  br i1 %fits, label %add, label %now
add:
  call void @llvm.memcpy.p0.p0.i64(ptr @wyve_out, ptr %text.bytes, i64 %text.length, i1 false)
  store i64 %then, ptr @wyve_out_used
  ret void
now:
  call void @wyve_out_write(ptr %text.bytes, i64 %text.length)
  ret void
}

define weak_odr void @Wyve$Output_print_(ptr %text.bytes, i64 %text.length) nounwind {
  %used = load i64, ptr @wyve_out_used
  %then = add i64 %used, %text.length
  %fits = icmp ule i64 %then, 65536
  br i1 %fits, label %add, label %full
add:
  %to = getelementptr inbounds i8, ptr @wyve_out, i64 %used
  call void @wyve_out_copy(ptr %to, ptr %text.bytes, i64 %text.length)
  store i64 %then, ptr @wyve_out_used
  ret void
full:
  call void @wyve_out_full(ptr %text.bytes, i64 %text.length)
  ret void
}
