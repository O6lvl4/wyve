; What gives back the places of large arrays (`pool_place.ll`), once there has been one. Each module that closes pools asks for it, also one that makes no such
; array: of two libraries in one program the linker takes the `wyve_pool_close` of either, and C may call it.
@wyve_pool_leaver = weak_odr hidden global ptr null

; before a pool closes: `s` is the state of the thread, and `cur` and `chunk` are the mark of the pool
define weak_odr hidden void @wyve_pool_leave(ptr %s, ptr %cur, ptr %chunk) nounwind alwaysinline {
  %how = load atomic ptr, ptr @wyve_pool_leaver monotonic, align 8
  %none = icmp eq ptr %how, null
  br i1 %none, label %done, label %some, !prof !{!"branch_weights", i32 64, i32 1}
some:
  call void @wyve_pool_leave_by(ptr %how, ptr %s, ptr %cur, ptr %chunk)
  br label %done
done:
  ret void
}
define weak_odr hidden void @wyve_pool_leave_by(ptr %how, ptr %s, ptr %cur, ptr %chunk) nounwind noinline {
  tail call void %how(ptr %s, ptr %cur, ptr %chunk)
  ret void
}
