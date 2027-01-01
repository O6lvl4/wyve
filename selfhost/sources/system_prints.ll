;;;; Wyve$System_openToRead_

define weak_odr i64 @Wyve$System_openToRead_(ptr %text.bytes, i64 %text.length) nounwind noinline {
  %path = alloca [4096 x i8]
  call void @wyve_out_flush()
  %short = icmp ult i64 %text.length, 4096
  br i1 %short, label %look, label %none
look:
  %zero = call ptr @memchr(ptr %text.bytes, i32 0, i64 %text.length)
  %clean = icmp eq ptr %zero, null
  br i1 %clean, label %copy, label %none
copy:
  call void @llvm.memcpy.p0.p0.i64(ptr %path, ptr %text.bytes, i64 %text.length, i1 false)
  %end = getelementptr i8, ptr %path, i64 %text.length
  store i8 0, ptr %end
  %fd = call i32 (ptr, i32, ...) @open(ptr %path, i32 0)
  %r = sext i32 %fd to i64
  ret i64 %r
none:
  ret i64 -1
}

;;;; Wyve$System_create_

define weak_odr i64 @Wyve$System_create_(ptr %text.bytes, i64 %text.length) nounwind noinline {
  %path = alloca [4096 x i8]
  call void @wyve_out_flush()
  %short = icmp ult i64 %text.length, 4096
  br i1 %short, label %look, label %none
look:
  %zero = call ptr @memchr(ptr %text.bytes, i32 0, i64 %text.length)
  %clean = icmp eq ptr %zero, null
  br i1 %clean, label %copy, label %none
copy:
  call void @llvm.memcpy.p0.p0.i64(ptr %path, ptr %text.bytes, i64 %text.length, i1 false)
  %end = getelementptr i8, ptr %path, i64 %text.length
  store i8 0, ptr %end
  %fd = call i32 @creat(ptr %path, i32 438)
  %r = sext i32 %fd to i64
  ret i64 %r
none:
  ret i64 -1
}

;;;; Wyve$System_openToAppend_

define weak_odr i64 @Wyve$System_openToAppend_(ptr %text.bytes, i64 %text.length) nounwind noinline {
  %path = alloca [4096 x i8]
  call void @wyve_out_flush()
  %short = icmp ult i64 %text.length, 4096
  br i1 %short, label %look, label %none
look:
  %zero = call ptr @memchr(ptr %text.bytes, i32 0, i64 %text.length)
  %clean = icmp eq ptr %zero, null
  br i1 %clean, label %copy, label %none
copy:
  call void @llvm.memcpy.p0.p0.i64(ptr %path, ptr %text.bytes, i64 %text.length, i1 false)
  %end = getelementptr i8, ptr %path, i64 %text.length
  store i8 0, ptr %end
  %file = call ptr @fopen(ptr %path, ptr @wyve_append)
  %opened = icmp ne ptr %file, null
  br i1 %opened, label %keep, label %none
keep:
  %its = call i32 @fileno(ptr %file)
  %fd = call i32 @dup(i32 %its)
  %closed = call i32 @fclose(ptr %file)
  %r = sext i32 %fd to i64
  ret i64 %r
none:
  ret i64 -1
}

;;;; Wyve$System_exists_

define weak_odr i64 @Wyve$System_exists_(ptr %text.bytes, i64 %text.length) nounwind noinline {
  %path = alloca [4096 x i8]
  call void @wyve_out_flush()
  %short = icmp ult i64 %text.length, 4096
  br i1 %short, label %look, label %none
look:
  %zero = call ptr @memchr(ptr %text.bytes, i32 0, i64 %text.length)
  %clean = icmp eq ptr %zero, null
  br i1 %clean, label %copy, label %none
copy:
  call void @llvm.memcpy.p0.p0.i64(ptr %path, ptr %text.bytes, i64 %text.length, i1 false)
  %end = getelementptr i8, ptr %path, i64 %text.length
  store i8 0, ptr %end
  %done = call i32 @access(ptr %path, i32 0)
  %r = sext i32 %done to i64
  ret i64 %r
none:
  ret i64 -1
}

;;;; Wyve$System_remove_

define weak_odr i64 @Wyve$System_remove_(ptr %text.bytes, i64 %text.length) nounwind noinline {
  %path = alloca [4096 x i8]
  call void @wyve_out_flush()
  %short = icmp ult i64 %text.length, 4096
  br i1 %short, label %look, label %none
look:
  %zero = call ptr @memchr(ptr %text.bytes, i32 0, i64 %text.length)
  %clean = icmp eq ptr %zero, null
  br i1 %clean, label %copy, label %none
copy:
  call void @llvm.memcpy.p0.p0.i64(ptr %path, ptr %text.bytes, i64 %text.length, i1 false)
  %end = getelementptr i8, ptr %path, i64 %text.length
  store i8 0, ptr %end
  %done = call i32 @remove(ptr %path)
  %r = sext i32 %done to i64
  ret i64 %r
none:
  ret i64 -1
}

;;;; Wyve$System_makeFolder_

define weak_odr i64 @Wyve$System_makeFolder_(ptr %text.bytes, i64 %text.length) nounwind noinline {
  %path = alloca [4096 x i8]
  call void @wyve_out_flush()
  %short = icmp ult i64 %text.length, 4096
  br i1 %short, label %look, label %none
look:
  %zero = call ptr @memchr(ptr %text.bytes, i32 0, i64 %text.length)
  %clean = icmp eq ptr %zero, null
  br i1 %clean, label %copy, label %none
copy:
  call void @llvm.memcpy.p0.p0.i64(ptr %path, ptr %text.bytes, i64 %text.length, i1 false)
  %end = getelementptr i8, ptr %path, i64 %text.length
  store i8 0, ptr %end
  %done = call i32 @mkdir(ptr %path, i32 511)
  %r = sext i32 %done to i64
  ret i64 %r
none:
  ret i64 -1
}

;;;; Wyve$System_folder_into_count_

define weak_odr i64 @Wyve$System_folder_into_count_(ptr %text.bytes, i64 %text.length, ptr %into, i64 %count) nounwind noinline {
  %path = alloca [4096 x i8]
  call void @wyve_out_flush()
  %short = icmp ult i64 %text.length, 4096
  br i1 %short, label %look, label %none
look:
  %zero = call ptr @memchr(ptr %text.bytes, i32 0, i64 %text.length)
  %clean = icmp eq ptr %zero, null
  br i1 %clean, label %copy, label %none
copy:
  call void @llvm.memcpy.p0.p0.i64(ptr %path, ptr %text.bytes, i64 %text.length, i1 false)
  %end = getelementptr i8, ptr %path, i64 %text.length
  store i8 0, ptr %end
  %dir = call ptr @opendir(ptr %path)
  %there = icmp ne ptr %dir, null
  br i1 %there, label %next, label %none
next:
  %at = phi i64 [ 0, %copy ], [ %at, %named ], [ %at, %dotted ], [ %to, %take ], [ %to, %put ]
  %entry = call ptr @readdir(ptr %dir)
  %last = icmp eq ptr %entry, null
  br i1 %last, label %done, label %named
named:
  %name = getelementptr i8, ptr %entry, i64 NAME_AT
  %n = call i64 @strlen(ptr %name)
  %first = load i8, ptr %name
  %dot = icmp eq i8 %first, 46
  %one = icmp eq i64 %n, 1
  %here = and i1 %dot, %one
  br i1 %here, label %next, label %dotted
dotted:
  %from1 = getelementptr i8, ptr %name, i64 1
  %second = load i8, ptr %from1
  %dot2 = icmp eq i8 %second, 46
  %two = icmp eq i64 %n, 2
  %dots = and i1 %dot, %dot2
  %above = and i1 %dots, %two
  br i1 %above, label %next, label %take
take:
  %room = add i64 %n, 1
  %to = add i64 %at, %room
  %fits = icmp ule i64 %to, %count
  br i1 %fits, label %put, label %next
put:
  %into.at = getelementptr i8, ptr %into, i64 %at
  call void @llvm.memcpy.p0.p0.i64(ptr %into.at, ptr %name, i64 %room, i1 false)
  br label %next
done:
  %closed = call i32 @closedir(ptr %dir)
  ret i64 %at
none:
  ret i64 -1
}

;;;; Wyve$System_textAt_into_count_

define weak_odr i64 @Wyve$System_textAt_into_count_(i64 %address, ptr %into, i64 %count) nounwind noinline {
  %there = icmp ne i64 %address, 0
  br i1 %there, label %take, label %none
take:
  %from = inttoptr i64 %address to ptr
  %asks = icmp eq i64 %count, 0
  br i1 %asks, label %measure, label %copy
measure:
  %length = call i64 @strlen(ptr %from)
  ret i64 %length
copy:
  ; whoever says how long it is has asked before
  call void @llvm.memcpy.p0.p0.i64(ptr %into, ptr %from, i64 %count, i1 false)
  ret i64 %count
none:
  ret i64 -1
}

;;;; Wyve$System_environment_into_count_

define weak_odr i64 @Wyve$System_environment_into_count_(ptr %text.bytes, i64 %text.length, ptr %into, i64 %count) nounwind noinline {
  %path = alloca [4096 x i8]
  %short = icmp ult i64 %text.length, 4096
  br i1 %short, label %look, label %none
look:
  %zero = call ptr @memchr(ptr %text.bytes, i32 0, i64 %text.length)
  %clean = icmp eq ptr %zero, null
  br i1 %clean, label %copy, label %none
copy:
  call void @llvm.memcpy.p0.p0.i64(ptr %path, ptr %text.bytes, i64 %text.length, i1 false)
  %end = getelementptr i8, ptr %path, i64 %text.length
  store i8 0, ptr %end
  %from = call ptr @getenv(ptr %path)
  %there = icmp ne ptr %from, null
  br i1 %there, label %take, label %none
take:
  %length = call i64 @strlen(ptr %from)
  %some = icmp ult i64 %count, %length
  %n = select i1 %some, i64 %count, i64 %length
  call void @llvm.memcpy.p0.p0.i64(ptr %into, ptr %from, i64 %n, i1 false)
  ret i64 %length
none:
  ret i64 -1
}

;;;; Wyve$System_read_into_count_

define weak_odr i64 @Wyve$System_read_into_count_(i64 %file, ptr %into, i64 %count) nounwind noinline {
  call void @wyve_out_flush()
  %some = icmp ult i64 %count, 1073741824
  %n = select i1 %some, i64 %count, i64 1073741824
  %fd = trunc i64 %file to i32
  %r = call i64 @read(i32 %fd, ptr %into, i64 %n)
  ret i64 %r
}

;;;; Wyve$System_input_count_

define weak_odr i64 @Wyve$System_input_count_(ptr %into, i64 %count) nounwind noinline {
  call void @wyve_out_flush()
  %some = icmp ult i64 %count, 1073741824
  %n = select i1 %some, i64 %count, i64 1073741824
  %r = call i64 @read(i32 0, ptr %into, i64 %n)
  ret i64 %r
}

;;;; Wyve$System_write_from_

define weak_odr i64 @Wyve$System_write_from_(i64 %file, ptr %text.bytes, i64 %text.length) nounwind noinline {
entry:
  %fd = trunc i64 %file to i32
  call void @wyve_out_flush()
  br label %next
next:
  %p = phi ptr [ %text.bytes, %entry ], [ %p2, %on ]
  %n = phi i64 [ %text.length, %entry ], [ %n2, %on ]
  %done = icmp eq i64 %n, 0
  br i1 %done, label %end, label %more
more:
  %some = icmp ult i64 %n, 1073741824
  %now = select i1 %some, i64 %n, i64 1073741824
  %w = call i64 @write(i32 %fd, ptr %p, i64 %now)
  %ok = icmp sgt i64 %w, 0
  br i1 %ok, label %on, label %bad
on:
  %p2 = getelementptr i8, ptr %p, i64 %w
  %n2 = sub i64 %n, %w
  br label %next
end:
  ret i64 0
bad:
  ret i64 -1
}

;;;; Wyve$System_complain_

define weak_odr void @Wyve$System_complain_(ptr %text.bytes, i64 %text.length) nounwind noinline {
entry:
  call void @wyve_out_flush()
  br label %next
next:
  %p = phi ptr [ %text.bytes, %entry ], [ %p2, %on ]
  %n = phi i64 [ %text.length, %entry ], [ %n2, %on ]
  %done = icmp eq i64 %n, 0
  br i1 %done, label %end, label %more
more:
  %some = icmp ult i64 %n, 1073741824
  %now = select i1 %some, i64 %n, i64 1073741824
  %w = call i64 @write(i32 2, ptr %p, i64 %now)
  %ok = icmp sgt i64 %w, 0
  br i1 %ok, label %on, label %bad
on:
  %p2 = getelementptr i8, ptr %p, i64 %w
  %n2 = sub i64 %n, %w
  br label %next
end:
  ret void
bad:
  ret void
}

;;;; Wyve$System_leftIn_

define weak_odr i64 @Wyve$System_leftIn_(i64 %file) nounwind noinline {
  call void @wyve_out_flush()
  %fd = trunc i64 %file to i32
  %here = call i64 @lseek(i32 %fd, i64 0, i32 1)
  %seeks = icmp sge i64 %here, 0
  br i1 %seeks, label %look, label %none
look:
  %end = call i64 @lseek(i32 %fd, i64 0, i32 2)
  %back = call i64 @lseek(i32 %fd, i64 %here, i32 0)
  %r = sub i64 %end, %here
  ret i64 %r
none:
  ret i64 -1
}

;;;; Wyve$System_close_

define weak_odr i64 @Wyve$System_close_(i64 %file) nounwind noinline {
  call void @wyve_out_flush()
  %fd = trunc i64 %file to i32
  %c = call i32 @close(i32 %fd)
  %r = sext i32 %c to i64
  ret i64 %r
}

;;;; Wyve$System_leave_

define weak_odr void @Wyve$System_leave_(i64 %code) nounwind noinline {
  call void @wyve_out_flush()
  %status = trunc i64 %code to i32
  call void @exit(i32 %status)
  ret void
}

;;;; Wyve$System_random

; 32 numbers from the system at a time, for each thread
@wyve_random = linkonce_odr hidden thread_local global [33 x i64] zeroinitializer

define weak_odr i64 @Wyve$System_random() nounwind noinline {
  %all = call ptr @llvm.threadlocal.address.p0(ptr @wyve_random)
  %left = load i64, ptr %all
  %none = icmp eq i64 %left, 0
  br i1 %none, label %fill, label %take
fill:
  %first = getelementptr i64, ptr %all, i64 1
  %failed = call i32 @getentropy(ptr %first, i64 256)
  %bad = icmp ne i32 %failed, 0
  br i1 %bad, label %stop, label %take
stop:
  call void @llvm.trap()
  unreachable
take:
  %n = phi i64 [ %left, %0 ], [ 32, %fill ]
  %at = getelementptr i64, ptr %all, i64 %n
  %value = load i64, ptr %at
  store i64 0, ptr %at
  %rest = sub i64 %n, 1
  store i64 %rest, ptr %all
  ret i64 %value
}

;;;; Wyve$System_now

define weak_odr i64 @Wyve$System_now() nounwind noinline {
  %t = alloca [2 x i64]
  %failed = call i32 @clock_gettime(i32 0, ptr %t)
  %bad = icmp ne i32 %failed, 0
  br i1 %bad, label %stop, label %take
stop:
  call void @llvm.trap()
  unreachable
take:
  %seconds = load i64, ptr %t
  %at = getelementptr i64, ptr %t, i64 1
  %rest = load i64, ptr %at
  %whole = mul i64 %seconds, 1000000000
  %all = add i64 %whole, %rest
  ret i64 %all
}

;;;; Wyve$System_uptime

define weak_odr i64 @Wyve$System_uptime() nounwind noinline {
  %t = alloca [2 x i64]
  %failed = call i32 @clock_gettime(i32 UPTIME, ptr %t)
  %bad = icmp ne i32 %failed, 0
  br i1 %bad, label %stop, label %take
stop:
  call void @llvm.trap()
  unreachable
take:
  %seconds = load i64, ptr %t
  %at = getelementptr i64, ptr %t, i64 1
  %rest = load i64, ptr %at
  %whole = mul i64 %seconds, 1000000000
  %all = add i64 %whole, %rest
  ret i64 %all
}

;;;; Wyve$System_offsetAt_

; How far the clock on the wall is before that of UTC then, in seconds, or 2^40 if there is none. It is the sixth word of a `struct tm`, on
; macOS and with both libraries of Linux.
define weak_odr i64 @Wyve$System_offsetAt_(i64 %seconds) nounwind noinline {
  %t = alloca i64
  %tm = alloca [10 x i64]
  store i64 %seconds, ptr %t
  call void @tzset()
  %r = call ptr @localtime_r(ptr %t, ptr %tm)
  %none = icmp eq ptr %r, null
  br i1 %none, label %out, label %take
take:
  %at = getelementptr i64, ptr %tm, i64 5
  %offset = load i64, ptr %at
  ret i64 %offset
out:
  ret i64 1099511627776
}

;;;; Wyve$System_argumentCount

define weak_odr i64 @Wyve$System_argumentCount() nounwind noinline {
  %argc = load i64, ptr @wyve_argc
  ret i64 %argc
}

;;;; Wyve$System_argumentLength_

define weak_odr i64 @Wyve$System_argumentLength_(i64 %index) nounwind noinline {
  %argc = load i64, ptr @wyve_argc
  %there = icmp ult i64 %index, %argc
  br i1 %there, label %look, label %none
look:
  %argv = load ptr, ptr @wyve_argv
  %at = getelementptr ptr, ptr %argv, i64 %index
  %from = load ptr, ptr %at
  %length = call i64 @strlen(ptr %from)
  ret i64 %length
none:
  ret i64 -1
}

;;;; Wyve$System_argument_into_count_

define weak_odr i64 @Wyve$System_argument_into_count_(i64 %index, ptr %into, i64 %count) nounwind noinline {
  %argc = load i64, ptr @wyve_argc
  %there = icmp ult i64 %index, %argc
  br i1 %there, label %look, label %none
look:
  %argv = load ptr, ptr @wyve_argv
  %at = getelementptr ptr, ptr %argv, i64 %index
  %from = load ptr, ptr %at
  %length = call i64 @strlen(ptr %from)
  %some = icmp ult i64 %count, %length
  %n = select i1 %some, i64 %count, i64 %length
  call void @llvm.memcpy.p0.p0.i64(ptr %into, ptr %from, i64 %n, i1 false)
  ret i64 %n
none:
  ret i64 -1
}

