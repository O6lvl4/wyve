
define internal void @wyve_heap_nothing(i32 %signal) nounwind noinline cold {
  call void @wyve_stop()
  unreachable
}

define internal void @wyve_heap_watch() nounwind {
  %a = call ptr @signal(i32 11, ptr @wyve_heap_nothing)
  %b = call ptr @signal(i32 BUS, ptr @wyve_heap_nothing)
  ret void
}
