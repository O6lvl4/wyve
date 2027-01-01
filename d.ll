declare void @use(ptr)
declare i32 @ask()
define i32 @late() nounwind "probe-stack"="inline-asm" {
  %q = call i32 @ask()
  %c = icmp eq i32 %q, 0
  br i1 %c, label %a, label %b
a:
  ret i32 0
b:
  %x = alloca [24 x i8]
  call void @use(ptr %x)
  call void @use(ptr %x)
  ret i32 1
}
