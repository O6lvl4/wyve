
@wyve_loop_fast = weak_odr hidden constant [27 x i8] c"hw.perflevel0.physicalcpu\00\00"

; how many fast cores a Mac has
define weak_odr hidden i64 @wyve_loop_cores() nounwind {
  %n = alloca i32
  %size = alloca i64
  store i32 0, ptr %n
  store i64 4, ptr %size
  %r = call i32 @sysctlbyname(ptr @wyve_loop_fast, ptr %n, ptr %size, ptr null, i64 0)
  %fast = load i32, ptr %n
  %known = icmp sgt i32 %fast, 0
  br i1 %known, label %yes, label %no
yes:
  %f = sext i32 %fast to i64
  ret i64 %f
no:
  %all = call i64 @sysconf(i32 58)
  ret i64 %all
}
