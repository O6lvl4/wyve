
define i32 @main(i32 %argc, ptr %argv) {
  %count = sext i32 %argc to i64
  store i64 %count, ptr @wyve_argc
  store ptr %argv, ptr @wyve_argv
  %tty = call i32 @isatty(i32 1)
  %file = icmp eq i32 %tty, 0
  %on = zext i1 %file to i8
  store i8 %on, ptr @wyve_out_on
  %used = select i1 %file, i64 0, i64 65536
  store i64 %used, ptr @wyve_out_used
  %r = call i32 @WYVProgram_main()
  call void @wyve_out_flush()
  ret i32 %r
}
declare i32 @isatty(i32)
