
define i32 @main(i32 %argc, ptr %argv) {
  %count = sext i32 %argc to i64
  store i64 %count, ptr @wyve_argc
  store ptr %argv, ptr @wyve_argv
  %r = call i32 @WYVProgram_main()
  ret i32 %r
}
