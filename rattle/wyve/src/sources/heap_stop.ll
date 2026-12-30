
@wyve_heap_says = private unnamed_addr constant [123 x i8] c"wyve: a property of `nil` was asked for, or a message was sent to it. Was the object made, and in `init` the arrays in it?\0A"

define internal void @wyve_heap_nothing(i32 %signal) nounwind noinline cold {
  call void @wyve_out_flush()
  %w = call i64 @write(i32 2, ptr @wyve_heap_says, i64 123)
  call void @wyve_stop()
  unreachable
}

define internal void @wyve_heap_watch() nounwind {
  %a = call ptr @signal(i32 11, ptr @wyve_heap_nothing)
  %b = call ptr @signal(i32 BUS, ptr @wyve_heap_nothing)
  ret void
}
