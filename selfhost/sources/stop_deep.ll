
@wyve_deep_says = private unnamed_addr constant [104 x i8] c"the program was stopped: its stack is used up, as too many methods called each other and none came back\0A"
@wyve_deep_room = internal global [65536 x i8] zeroinitializer, align 16
@wyve_deep_start = internal global i64 0

; A memory fault. One between where the stack began and a little below its end is a stack that is used up: its last page cannot be written.
define internal void @wyve_fell(i32 %signal, ptr %info, ptr %context) nounwind noinline cold {
  %limit = alloca [2 x i64]
  %at.p = getelementptr i8, ptr %info, i64 INFO
  %at = load i64, ptr %at.p
  %start = load i64, ptr @wyve_deep_start
  %r = call i32 @getrlimit(i32 3, ptr %limit)
  %size = load i64, ptr %limit
  %under = sub i64 %start, %at
  %most = add i64 %size, 1048576
  %in = icmp ult i64 %under, %most
  %known = icmp eq i32 %r, 0
  %deep = and i1 %in, %known
  br i1 %deep, label %says, label %other
says:
  call void @wyve_out_flush()
  %w = call i64 @write(i32 2, ptr @wyve_deep_says, i64 104)
  call void @llvm.trap()
  unreachable
other:
OTHER
  ret void
}

; The handler cannot run on a stack that is used up, so it has a small one of its own.
define internal void @wyve_deep_watch(ptr %here) nounwind noinline {
  %start = ptrtoint ptr %here to i64
  store i64 %start, ptr @wyve_deep_start
  %stack = alloca {ptr, i64, i64}
  store {ptr, i64, i64} {ptr @wyve_deep_room, i64 SECOND, i64 THIRD}, ptr %stack
  %a = call i32 @sigaltstack(ptr %stack, ptr null)
  %action = alloca [20 x i64]
  store [20 x i64] zeroinitializer, ptr %action
  store ptr @wyve_fell, ptr %action
  %flags = getelementptr i8, ptr %action, i64 FLAGSAT
  store i32 FLAGS, ptr %flags
  %b = call i32 @sigaction(i32 11, ptr %action, ptr null)
  %c = call i32 @sigaction(i32 BUS, ptr %action, ptr null)
  ret void
}
declare ptr @llvm.frameaddress.p0(i32 immarg)
declare i32 @getrlimit(i32, ptr)
declare i32 @sigaltstack(ptr, ptr)
declare i32 @sigaction(i32, ptr, ptr)
