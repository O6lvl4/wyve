
; An array from outside a pool that closes, and may have grown in it. If it moved, a copy goes aside before the pool
; closes. If it became longer where it was, it only has to be held: no more than one can, the last before the pool.
define weak_odr ptr @wyve_pool_aside(ptr %now, ptr %then, i64 %bytes) nounwind alwaysinline {
  %same = icmp eq ptr %now, %then
  br i1 %same, label %none, label %some
none:
  ret ptr null
some:
  %c = call ptr @wyve_pool_copy(ptr %now, i64 %bytes)
  ret ptr %c
}

; after it has closed, and before anything else is put there
define weak_odr void @wyve_pool_hold(ptr %now, i64 %n, ptr %then, i64 %m, i64 %bytes) nounwind alwaysinline {
  %same = icmp eq ptr %now, %then
  %other = icmp ne i64 %n, %m
  %longer = and i1 %same, %other
  br i1 %longer, label %hold, label %done
hold:
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool)
  %more = add i64 %bytes, 15
  %up = and i64 %more, -16
  %end = getelementptr i8, ptr %now, i64 %up
  store ptr %end, ptr %s
  br label %done
done:
  ret void
}

; with the zeros after its end, up to where it would grow
define weak_odr ptr @wyve_pool_copy(ptr %from, i64 %bytes) nounwind noinline cold {
  %more = add i64 %bytes, 15
  %up = and i64 %more, -16
  %size = add i64 %up, 16
  %c = call ptr @malloc(i64 %size)
  %empty = icmp eq ptr %c, null
  br i1 %empty, label %trap, label %fill
fill:
  call void @llvm.memcpy.p0.p0.i64(ptr %c, ptr %from, i64 %up, i1 false)
  ret ptr %c
trap:
  call void @llvm.trap()
  unreachable
}

; and then its place in the pool outside: where it was before, if there is room
define weak_odr ptr @wyve_pool_settle(ptr %copy, ptr %now, i64 %bytes, ptr %then, i64 %had, i1 %alone) nounwind alwaysinline {
  %none = icmp eq ptr %copy, null
  br i1 %none, label %stay, label %move
stay:
  ret ptr %now
move:
  %to = call ptr @wyve_pool_back(ptr %copy, i64 %bytes, ptr %then, i64 %had, i1 %alone)
  ret ptr %to
}

define weak_odr ptr @wyve_pool_back(ptr %copy, i64 %bytes, ptr %then, i64 %had, i1 %alone) nounwind noinline cold {
  %to = call ptr @wyve_pool_stretch(ptr %then, i64 %had, i64 %bytes, i1 %alone)
  %more = add i64 %bytes, 15
  %up = and i64 %more, -16
  call void @llvm.memcpy.p0.p0.i64(ptr %to, ptr %copy, i64 %up, i1 false)
  call void @free(ptr %copy)
  ret ptr %to
}
