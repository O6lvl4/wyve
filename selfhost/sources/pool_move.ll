
; what `pool_left.ll` keeps: the array that was left, and where the next one that is made longer begins and ends if it may grow over that
%wyve.left = type { ptr, ptr, ptr }
@wyve_pool_left = weak_odr hidden thread_local global %wyve.left zeroinitializer

define weak_odr ptr @wyve_pool_stretch(ptr %from.0, i64 %had, i64 %bytes, i1 %alone.0) nounwind noinline cold {
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool)
  %more = add i64 %bytes, 15
  %bad = icmp ult i64 %more, %bytes
  br i1 %bad, label %trap, label %fine
fine:
  %up = and i64 %more, -16
  %l = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool_left)
  %l.base = getelementptr %wyve.left, ptr %l, i64 0, i32 1
  %l.end = getelementptr %wyve.left, ptr %l, i64 0, i32 2
  %base = load ptr, ptr %l.base
  %l.to = load ptr, ptr %l.end
  store ptr null, ptr %l.base
  %l.a = ptrtoint ptr %base to i64
  %l.b = ptrtoint ptr %l.to to i64
  %l.has = sub i64 %l.b, %l.a
  %l.is = icmp ne ptr %base, null
  %l.fits = icmp uge i64 %up, %l.has
  %over = and i1 %l.is, %l.fits
  %from = select i1 %over, ptr %base, ptr %from.0
  ; in another place nobody else has it yet
  %l.new = icmp ne ptr %from, %from.0
  %alone = or i1 %l.new, %alone.0
  ; its memory was zeroed up to here, whatever its length
  %had.more = add i64 %had, 15
  %had.up = and i64 %had.more, -16
  %held = select i1 %over, i64 %l.has, i64 %had.up
  %after = getelementptr i8, ptr %from, i64 %held
  %rest = sub i64 %up, %held
  %cur = load ptr, ptr %s
  %s.end = getelementptr %wyve.pool, ptr %s, i64 0, i32 1
  %end = load ptr, ptr %s.end
  %a = ptrtoint ptr %cur to i64
  %b = ptrtoint ptr %end to i64
  %left = sub i64 %b, %a
  %last = icmp eq ptr %after, %cur
  %room = icmp ule i64 %rest, %left
  %may = and i1 %last, %room
  %stay = and i1 %may, %alone
  br i1 %stay, label %longer, label %move
longer:
  %next = getelementptr i8, ptr %cur, i64 %rest
  store ptr %next, ptr %s
  %high = getelementptr %wyve.pool, ptr %s, i64 0, i32 3
  %zero = load ptr, ptr %high
  %used = icmp ult ptr %cur, %zero
  br i1 %used, label %clear, label %done
clear:
  ; only what was written to: the rest may be a hundred times as much
  %z = ptrtoint ptr %zero to i64
  %dirty = sub i64 %z, %a
  %more.dirty = icmp ult i64 %dirty, %rest
  %some = select i1 %more.dirty, i64 %dirty, i64 %rest
  call void @llvm.memset.p0.i64(ptr align 16 %cur, i8 0, i64 %some, i1 false)
  br label %done
done:
  ret ptr %from
move:
  %fits = icmp ule i64 %up, %left
  br i1 %fits, label %here, label %new
here:
  %h = call ptr @wyve_pool_alloc(i64 %bytes)
  br label %copy
new:
  %huge = icmp ugt i64 %up, 1099511627776
  %times = shl i64 %up, 2
  ; twice the length, and a little, twice
  %four = add i64 %times, 4096
  %want = select i1 %huge, i64 %up, i64 %four
  %n = call ptr @wyve_pool_grow(ptr %s, i64 %up, i64 %want, i1 true)
  br label %copy
copy:
  %to = phi ptr [ %h, %here ], [ %n, %new ]
  call void @llvm.memcpy.p0.p0.i64(ptr %to, ptr %from.0, i64 %had, i1 false)
  ret ptr %to
trap:
  call void @llvm.trap()
  unreachable
}
