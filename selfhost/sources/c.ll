
; a string as C wants it: a copy with a 0 at its end. With a 0 inside C would see less than there is, so that stops
define internal ptr @wyve_c_text(ptr %text, i64 %length) nounwind {
  %zero = call ptr @memchr(ptr %text, i32 0, i64 %length)
  %clean = icmp eq ptr %zero, null
  br i1 %clean, label %make, label %stop
make:
  %size = add i64 %length, 1
  %copy = call ptr @malloc(i64 %size)
  %none = icmp eq ptr %copy, null
  br i1 %none, label %stop, label %fill
fill:
  call void @llvm.memcpy.p0.p0.i64(ptr %copy, ptr %text, i64 %length, i1 false)
  %end = getelementptr i8, ptr %copy, i64 %length
  store i8 0, ptr %end
  ret ptr %copy
stop:
  call void @llvm.trap()
  unreachable
}

; a length that has 32 bits in C, and has to fit there
define internal i32 @wyve_c_short(i64 %n, i64 %most) nounwind alwaysinline {
  %fits = icmp ule i64 %n, %most
  br i1 %fits, label %go, label %stop
stop:
  call void @llvm.trap()
  unreachable
go:
  %short = trunc i64 %n to i32
  ret i32 %short
}

; an object of C, which has to be there
define internal ptr @wyve_c_there(i64 %place) nounwind alwaysinline {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %stop, label %go
stop:
  call void @llvm.trap()
  unreachable
go:
  %object = inttoptr i64 %place to ptr
  ret ptr %object
}
