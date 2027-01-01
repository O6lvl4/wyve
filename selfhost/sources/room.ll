
; an array of a method, zeroed
define linkonce_odr hidden noalias ptr @wyve_room(i64 %n, i64 %size) nounwind alwaysinline {
  %p = call ptr @calloc(i64 %n, i64 %size)
  %none = icmp eq ptr %p, null
  br i1 %none, label %done, label %look
look:
  ; there is as much, so this does not wrap
  %bytes = mul i64 %n, %size
  %large = icmp uge i64 %bytes, 4194304
  br i1 %large, label %ask, label %done
ask:
  call void @wyve_large(ptr %p, i64 %bytes)
  br label %done
done:
  ret ptr %p
}
