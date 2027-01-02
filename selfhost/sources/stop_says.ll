
@wyve_why.0 = private unnamed_addr constant [27 x i8] c"one of its run-time checks\00"
@wyve_why.1 = private unnamed_addr constant [54 x i8] c"there is nothing at this place of the array or string\00"
@wyve_why.2 = private unnamed_addr constant [53 x i8] c"a number is too large or too small for where it goes\00"
@wyve_why.3 = private unnamed_addr constant [18 x i8] c"this divides by 0\00"
@wyve_why.4 = private unnamed_addr constant [28 x i8] c"there is no memory for this\00"
@wyve_why.5 = private unnamed_addr constant [111 x i8] c"there is nothing at this place of the array or string, or a number is too large or too small for where it goes\00"
@wyve_why.6 = private unnamed_addr constant [75 x i8] c"this divides by 0, or a number is too large or too small for where it goes\00"
@wyve_why.7 = private unnamed_addr constant [130 x i8] c"there is nothing at this place of the array or string, a number is too large or too small for where it goes, or this divides by 0\00"
@wyve_why.8 = private unnamed_addr constant [56 x i8] c"this shifts a number by as many bits as it has, or more\00"
@wyve_why.9 = private unnamed_addr constant [113 x i8] c"a number is too large or too small for where it goes, or this shifts a number by as many bits as it has, or more\00"
@wyve_why.10 = private unnamed_addr constant [38 x i8] c"a bit that is 1 was looked for in a 0\00"
@wyve_why.11 = private unnamed_addr constant [95 x i8] c"a number is too large or too small for where it goes, or a bit that is 1 was looked for in a 0\00"
@wyve_why.12 = private unnamed_addr constant [38 x i8] c"no case of a `switch` has this number\00"
@wyve_why.13 = private unnamed_addr constant [46 x i8] c"an object is of another type than a cast says\00"
@wyve_why.line = private unnamed_addr constant [37 x i8] c"%s:%zu: the program was stopped: %s\0A\00"
@wyve_why.near = private unnamed_addr constant [48 x i8] c"%s: the program was stopped: %s, near line %zu\0A\00"
@wyve_why.name = private unnamed_addr constant [36 x i8] c"the program was stopped: %s, in %s\0A\00"
@wyve_why.only = private unnamed_addr constant [55 x i8] c"the program was stopped by one of its run-time checks\0A\00"
@wyve_why.all = private unnamed_addr constant [14 x ptr] [ptr @wyve_why.0, ptr @wyve_why.1, ptr @wyve_why.2, ptr @wyve_why.3, ptr @wyve_why.4, ptr @wyve_why.5, ptr @wyve_why.6, ptr @wyve_why.7, ptr @wyve_why.8, ptr @wyve_why.9, ptr @wyve_why.10, ptr @wyve_why.11, ptr @wyve_why.12, ptr @wyve_why.13]
@wyve_why.told = internal global i32 0

; `%n`: four bits for what was asked, one for a line that is only near, and the lines from the first one of the method, with 1 for the first. 0 for no line
define hidden void @wyve_stop_at(ptr %at, i64 %n) nounwind noinline cold noreturn {
  %others = atomicrmw xchg ptr @wyve_why.told, i32 1 seq_cst
  %first.one = icmp eq i32 %others, 0
  br i1 %first.one, label %tell, label %wait
wait:
  ; another thread says it, and ends the program
  %w = call i32 @pause()
  br label %wait
tell:
  call void @wyve_out_flush()
  %none = icmp eq ptr %at, null
  br i1 %none, label %only, label %some
only:
  %o = call i32 (i32, ptr, ...) @dprintf(i32 2, ptr @wyve_why.only)
  br label %stop
some:
  %kind = and i64 %n, 15
  %why.p = getelementptr inbounds [14 x ptr], ptr @wyve_why.all, i64 0, i64 %kind
  %why = load ptr, ptr %why.p
  %which = load i32, ptr %at, align 4
  %first.p = getelementptr i8, ptr %at, i64 4
  %first.w = load i32, ptr %first.p, align 4
  %first = zext i32 %first.w to i64
  %more = lshr i64 %n, 5
  %own = icmp ne i32 %first.w, 0
  %list = select i1 %own, ptr @wyve_why.files, ptr @wyve_why.names
  br label %look
look:
  ; the texts stand one after the other
  %text = phi ptr [ %list, %some ], [ %after, %skip ]
  %left = phi i32 [ %which, %some ], [ %fewer, %skip ]
  %here = icmp eq i32 %left, 0
  br i1 %here, label %found, label %skip
skip:
  %long = call i64 @strlen(ptr %text)
  %past = add i64 %long, 1
  %after = getelementptr i8, ptr %text, i64 %past
  %fewer = sub i32 %left, 1
  br label %look
found:
  br i1 %own, label %lined, label %named
named:
  %a = call i32 (i32, ptr, ...) @dprintf(i32 2, ptr @wyve_why.name, ptr %why, ptr %text)
  br label %stop
lined:
  %far = icmp eq i64 %more, 0
  %back = select i1 %far, i64 0, i64 1
  %sum = add i64 %first, %more
  %line = sub i64 %sum, %back
  ; without a line, it is that of the method
  %near.bit = and i64 %n, 16
  %near.0 = icmp ne i64 %near.bit, 0
  %near = or i1 %near.0, %far
  br i1 %near, label %about, label %exact
about:
  %b = call i32 (i32, ptr, ...) @dprintf(i32 2, ptr @wyve_why.near, ptr %text, ptr %why, i64 %line)
  br label %stop
exact:
  %c = call i32 (i32, ptr, ...) @dprintf(i32 2, ptr @wyve_why.line, ptr %text, i64 %line, ptr %why)
  br label %stop
stop:
  call void @llvm.trap()
  unreachable
}
