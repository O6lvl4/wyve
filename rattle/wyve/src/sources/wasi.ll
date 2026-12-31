;;;; malloc
declare ptr @malloc(i32)

define internal noalias ptr @wyve_wasi_malloc(i64 %n) nounwind {
  %big = icmp ugt i64 %n, 4294967295
  br i1 %big, label %none, label %fits
none:
  ret ptr null
fits:
  %s = trunc i64 %n to i32
  %p = call ptr @malloc(i32 %s)
  ret ptr %p
}
;;;; calloc
declare ptr @calloc(i32, i32)

define internal noalias ptr @wyve_wasi_calloc(i64 %m, i64 %n) nounwind {
  %both = or i64 %m, %n
  %big = icmp ugt i64 %both, 4294967295
  br i1 %big, label %none, label %fits
none:
  ret ptr null
fits:
  %a = trunc i64 %m to i32
  %s = trunc i64 %n to i32
  %p = call ptr @calloc(i32 %a, i32 %s)
  ret ptr %p
}
;;;; realloc
declare ptr @realloc(ptr, i32)

define internal ptr @wyve_wasi_realloc(ptr %old, i64 %n) nounwind {
  %big = icmp ugt i64 %n, 4294967295
  br i1 %big, label %none, label %fits
none:
  ret ptr null
fits:
  %s = trunc i64 %n to i32
  %p = call ptr @realloc(ptr %old, i32 %s)
  ret ptr %p
}
;;;; posix_memalign
declare i32 @posix_memalign(ptr, i32, i32)

define internal i32 @wyve_wasi_posix_memalign(ptr %out, i64 %align, i64 %n) nounwind {
  %big = icmp ugt i64 %n, 4294967295
  br i1 %big, label %none, label %fits
none:
  ret i32 12
fits:
  %a = trunc i64 %align to i32
  %s = trunc i64 %n to i32
  %r = call i32 @posix_memalign(ptr %out, i32 %a, i32 %s)
  ret i32 %r
}
;;;; memcmp
declare i32 @memcmp(ptr, ptr, i32) nounwind readonly

define internal i32 @wyve_wasi_memcmp(ptr %a, ptr %b, i64 %n) nounwind {
  %big = icmp ugt i64 %n, 4294967295
  br i1 %big, label %none, label %fits
none:
  call void @llvm.trap()
  unreachable
fits:
  %s = trunc i64 %n to i32
  %r = call i32 @memcmp(ptr %a, ptr %b, i32 %s)
  ret i32 %r
}
;;;; memchr
declare ptr @memchr(ptr, i32, i32)

define internal ptr @wyve_wasi_memchr(ptr %a, i32 %c, i64 %n) nounwind {
  %big = icmp ugt i64 %n, 4294967295
  br i1 %big, label %none, label %fits
none:
  call void @llvm.trap()
  unreachable
fits:
  %s = trunc i64 %n to i32
  %r = call ptr @memchr(ptr %a, i32 %c, i32 %s)
  ret ptr %r
}
;;;; strlen
declare i32 @strlen(ptr)

define internal i64 @wyve_wasi_strlen(ptr %a) nounwind {
  %r = call i32 @strlen(ptr %a)
  %l = zext i32 %r to i64
  ret i64 %l
}
;;;; read
declare i32 @read(i32, ptr, i32)

define internal i64 @wyve_wasi_read(i32 %fd, ptr %a, i64 %n) nounwind {
  %big = icmp ugt i64 %n, 4294967295
  br i1 %big, label %none, label %fits
none:
  call void @llvm.trap()
  unreachable
fits:
  %s = trunc i64 %n to i32
  %r = call i32 @read(i32 %fd, ptr %a, i32 %s)
  %l = sext i32 %r to i64
  ret i64 %l
}
;;;; write
declare i32 @write(i32, ptr, i32)

define internal i64 @wyve_wasi_write(i32 %fd, ptr %a, i64 %n) nounwind {
  %big = icmp ugt i64 %n, 4294967295
  br i1 %big, label %none, label %fits
none:
  call void @llvm.trap()
  unreachable
fits:
  %s = trunc i64 %n to i32
  %r = call i32 @write(i32 %fd, ptr %a, i32 %s)
  %l = sext i32 %r to i64
  ret i64 %l
}
;;;; getentropy
declare i32 @getentropy(ptr, i32)

define internal i32 @wyve_wasi_getentropy(ptr %a, i64 %n) nounwind {
  %big = icmp ugt i64 %n, 4294967295
  br i1 %big, label %none, label %fits
none:
  call void @llvm.trap()
  unreachable
fits:
  %s = trunc i64 %n to i32
  %r = call i32 @getentropy(ptr %a, i32 %s)
  ret i32 %r
}
;;;; tzset
define internal void @wyve_wasi_tzset() nounwind {
  ret void
}
;;;; localtime_r
; There is no clock on the wall
define internal ptr @wyve_wasi_localtime_r(ptr %t, ptr %tm) nounwind {
  ret ptr null
}
;;;; clock_gettime
@_CLOCK_REALTIME = external constant i8
@_CLOCK_MONOTONIC = external constant i8
declare i32 @clock_gettime(ptr, ptr)

define internal i32 @wyve_wasi_clock_gettime(i32 %clock, ptr %out) nounwind {
  %day = icmp eq i32 %clock, 0
  %which = select i1 %day, ptr @_CLOCK_REALTIME, ptr @_CLOCK_MONOTONIC
  %r = call i32 @clock_gettime(ptr %which, ptr %out)
  %at = getelementptr i8, ptr %out, i64 8
  %n = load i32, ptr %at
  %l = zext i32 %n to i64
  store i64 %l, ptr %at
  ret i32 %r
}
;;;; llvm.umul.with.overflow.i64
declare {i64, i1} @llvm.umul.with.overflow.i64(i64, i64)

; WebAssembly has no instruction that says whether a product of 64 bits fits, and LLVM calls a function that works out 128. Two
; numbers of up to 32 bits always fit, and rows times columns are such numbers.
define internal {i64, i1} @wyve_wasi_llvm.umul.with.overflow.i64(i64 %a, i64 %b) nounwind alwaysinline {
  %both = or i64 %a, %b
  %small = icmp ult i64 %both, 4294967296
  br i1 %small, label %fits, label %ask
fits:
  %p = mul nuw i64 %a, %b
  %one = insertvalue {i64, i1} {i64 0, i1 false}, i64 %p, 0
  ret {i64, i1} %one
ask:
  %other = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %a, i64 %b)
  ret {i64, i1} %other
}

;;;; llvm.smul.with.overflow.i64
declare {i64, i1} @llvm.smul.with.overflow.i64(i64, i64)

; The same with a sign: from -2^31 to 2^31 - 1
define internal {i64, i1} @wyve_wasi_llvm.smul.with.overflow.i64(i64 %a, i64 %b) nounwind alwaysinline {
  %a.up = add i64 %a, 2147483648
  %b.up = add i64 %b, 2147483648
  %both = or i64 %a.up, %b.up
  %small = icmp ult i64 %both, 4294967296
  br i1 %small, label %fits, label %ask
fits:
  %p = mul nsw i64 %a, %b
  %one = insertvalue {i64, i1} {i64 0, i1 false}, i64 %p, 0
  ret {i64, i1} %one
ask:
  %other = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %a, i64 %b)
  ret {i64, i1} %other
}

