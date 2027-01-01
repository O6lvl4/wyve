
; pools
%wyve.pool = type { ptr, ptr, ptr, ptr } ; next free byte, end, newest chunk, zero from here on
@wyve_pool = weak_odr thread_local global %wyve.pool zeroinitializer
@wyve_pool_chunk = weak global i64 65536
@wyve_pool_spare = weak global ptr null

define weak_odr void @wyve_pool_keep(ptr %c) nounwind noinline cold {
  %least = load i64, ptr @wyve_pool_chunk
  %c.end = getelementptr i8, ptr %c, i64 8
  %end = load ptr, ptr %c.end
  %a = ptrtoint ptr %c to i64
  %b = ptrtoint ptr %end to i64
  %size = sub i64 %b, %a
  %each = icmp eq i64 %least, 0
  ; what was written to counts: the rest may be addresses only
  %c.high = getelementptr i8, ptr %c, i64 16
  %high = load ptr, ptr %c.high
  %h = ptrtoint ptr %high to i64
  %used = sub i64 %h, %a
  %much = icmp ugt i64 %used, KEPT
  %no = or i1 %each, %much
  br i1 %no, label %give, label %swap
swap:
  %old = atomicrmw xchg ptr @wyve_pool_spare, ptr %c acq_rel
  %none = icmp eq ptr %old, null
  br i1 %none, label %done, label %which
which:
  %o.end = getelementptr i8, ptr %old, i64 8
  %oe = load ptr, ptr %o.end
  %oa = ptrtoint ptr %old to i64
  %ob = ptrtoint ptr %oe to i64
  %osize = sub i64 %ob, %oa
  %larger = icmp ugt i64 %osize, %size
  br i1 %larger, label %again, label %drop
again:
  %other = atomicrmw xchg ptr @wyve_pool_spare, ptr %old acq_rel
  br label %drop
drop:
  %out = phi ptr [ %old, %which ], [ %other, %again ]
  call void @free(ptr %out)
  ret void
give:
  call void @free(ptr %c)
  ret void
done:
  ret void
}

; a chunk of `size` bytes, or of `least` if there are not so many addresses
define weak_odr ptr @wyve_pool_get(i64 %size, i64 %least) nounwind noinline cold {
  %spare = atomicrmw xchg ptr @wyve_pool_spare, ptr null acq_rel
  %none = icmp eq ptr %spare, null
  br i1 %none, label %new, label %look
look:
  %s.end = getelementptr i8, ptr %spare, i64 8
  %end = load ptr, ptr %s.end
  %a = ptrtoint ptr %spare to i64
  %b = ptrtoint ptr %end to i64
  %has = sub i64 %b, %a
  %will = icmp uge i64 %has, %size
  br i1 %will, label %use, label %back
use:
  ret ptr %spare
back:
  call void @wyve_pool_keep(ptr %spare)
  br label %new
new:
  %most = call ptr @calloc(i64 1, i64 %size)
  %none.most = icmp eq ptr %most, null
  br i1 %none.most, label %fewer, label %fill
fewer:
  %few = call ptr @calloc(i64 1, i64 %least)
  %empty = icmp eq ptr %few, null
  br i1 %empty, label %trap, label %fill
fill:
  %c = phi ptr [ %most, %new ], [ %few, %fewer ]
  %got = phi i64 [ %size, %new ], [ %least, %fewer ]
  %c.end = getelementptr i8, ptr %c, i64 8
  %e = getelementptr i8, ptr %c, i64 %got
  store ptr %e, ptr %c.end
  %c.high = getelementptr i8, ptr %c, i64 16
  %at = getelementptr i8, ptr %c, i64 32
  store ptr %at, ptr %c.high
LARGE  ret ptr %c
trap:
  call void @llvm.trap()
  unreachable
}

; `up` bytes in a new chunk, with room for `want` in all
define weak_odr noalias ptr @wyve_pool_grow(ptr %s, i64 %up, i64 %want, i1 %zeroed) nounwind noinline cold {
  %least = load i64, ptr @wyve_pool_chunk
  %few = icmp ult i64 %want, %least
  %most = select i1 %few, i64 %least, i64 %want
  %alone = icmp eq i64 %least, 0
  %asks = select i1 %alone, i64 %up, i64 %most
LONG  %size = add i64 %room, 32
  ; what there has to be, if there are not so many addresses
  %needs = add i64 %up, 32
  %bad = icmp ult i64 %needs, %up
  br i1 %bad, label %trap, label %get
get:
  %c = call ptr @wyve_pool_get(i64 %size, i64 %needs)
  %newest = getelementptr %wyve.pool, ptr %s, i64 0, i32 2
  %old = load ptr, ptr %newest
  store ptr %old, ptr %c
  %c.end = getelementptr i8, ptr %c, i64 8
  %end = load ptr, ptr %c.end
  store ptr %c, ptr %newest
  %FIRST = getelementptr i8, ptr %c, i64 32
WHOLE  %cur = getelementptr i8, ptr %at, i64 %up
  store ptr %cur, ptr %s
  %s.end = getelementptr %wyve.pool, ptr %s, i64 0, i32 1
  store ptr %end, ptr %s.end
  %c.high = getelementptr i8, ptr %c, i64 16
  %zero = load ptr, ptr %c.high
  %high = getelementptr %wyve.pool, ptr %s, i64 0, i32 3
  store ptr %zero, ptr %high
  %used = icmp ult ptr %at, %zero
  %must = and i1 %used, %zeroed
  br i1 %must, label %clear, label %done
clear:
  %z = ptrtoint ptr %zero to i64
  %z.at = ptrtoint ptr %at to i64
  %dirty = sub i64 %z, %z.at
  %more.dirty = icmp ult i64 %dirty, %up
  %some = select i1 %more.dirty, i64 %dirty, i64 %up
  call void @llvm.memset.p0.i64(ptr align 16 %at, i8 0, i64 %some, i1 false)
  br label %done
done:
  ret ptr %at
trap:
  call void @llvm.trap()
  unreachable
}

define weak_odr noalias ptr @wyve_pool_alloc(i64 %bytes) nounwind {
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool)
  %more = add i64 %bytes, 15
  %bad = icmp ult i64 %more, %bytes
  br i1 %bad, label %trap, label %fine
fine:
  %up = and i64 %more, -16
  %cur = load ptr, ptr %s
  %s.end = getelementptr %wyve.pool, ptr %s, i64 0, i32 1
  %end = load ptr, ptr %s.end
  %a = ptrtoint ptr %cur to i64
  %b = ptrtoint ptr %end to i64
  %left = sub i64 %b, %a
  ; also for nothing at all when there is no chunk yet: null is for an array that is gone
  %full = icmp ule i64 %left, %up
  br i1 %full, label %grow, label %take
take:
  %next = getelementptr i8, ptr %cur, i64 %up
  store ptr %next, ptr %s
  %high = getelementptr %wyve.pool, ptr %s, i64 0, i32 3
  %zero = load ptr, ptr %high
  %used = icmp ult ptr %cur, %zero
  br i1 %used, label %clear, label %clean
clear:
  ; from 16 to 64 bytes, which most are, without a call: two stores that may lie over each other
  %small = add i64 %up, -16
  %few = icmp ult i64 %small, 49
  br i1 %few, label %little, label %much
little:
  %tail = getelementptr i8, ptr %next, i64 -16
  store <2 x i64> zeroinitializer, ptr %cur, align 16
  store <2 x i64> zeroinitializer, ptr %tail, align 16
  %more.than = icmp ugt i64 %up, 32
  br i1 %more.than, label %middle, label %clean
middle:
  %second = getelementptr i8, ptr %cur, i64 16
  %third = getelementptr i8, ptr %next, i64 -32
  store <2 x i64> zeroinitializer, ptr %second, align 16
  store <2 x i64> zeroinitializer, ptr %third, align 16
  br label %clean
much:
  call void @llvm.memset.p0.i64(ptr align 16 %cur, i8 0, i64 %up, i1 false)
  br label %clean
clean:
  ret ptr %cur
grow:
  %new = call ptr @wyve_pool_grow(ptr %s, i64 %up, i64 %up, i1 true)
  ret ptr %new
trap:
  call void @llvm.trap()
  unreachable
}

; the first one makes the first chunk, or every pool would make and free its own
define weak_odr {ptr, ptr} @wyve_pool_open() nounwind {
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool)
  %newest = getelementptr %wyve.pool, ptr %s, i64 0, i32 2
  %have = load ptr, ptr %newest
  %none = icmp eq ptr %have, null
  br i1 %none, label %first, label %mark
first:
  %new = call ptr @wyve_pool_grow(ptr %s, i64 0, i64 0, i1 true)
  br label %mark
mark:
  %cur = load ptr, ptr %s
  %c = load ptr, ptr %newest
  %m = insertvalue {ptr, ptr} undef, ptr %cur, 0
  %m2 = insertvalue {ptr, ptr} %m, ptr %c, 1
  ret {ptr, ptr} %m2
}

define weak_odr void @wyve_pool_close({ptr, ptr} %m) nounwind {
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool)
  %cur = extractvalue {ptr, ptr} %m, 0
  %chunk = extractvalue {ptr, ptr} %m, 1
  %newest = getelementptr %wyve.pool, ptr %s, i64 0, i32 2
  %high = getelementptr %wyve.pool, ptr %s, i64 0, i32 3
  %came = load ptr, ptr %s
  store ptr %cur, ptr %s
  %first = load ptr, ptr %newest
  %same = icmp eq ptr %first, %chunk
  %was = load ptr, ptr %high
  %past = icmp ugt ptr %came, %was
  %now = select i1 %past, ptr %came, ptr %was
  br i1 %same, label %here, label %newer
here:
  store ptr %now, ptr %high
  ret void
newer:
  br label %drop
drop:
  %c = phi ptr [ %first, %newer ], [ %before, %drop ]
  ; of the newest it is known how far it was used
  %c.used = phi ptr [ %now, %newer ], [ null, %drop ]
  %before = load ptr, ptr %c
  %d.end = getelementptr i8, ptr %c, i64 8
  %all = load ptr, ptr %d.end
  %unknown = icmp eq ptr %c.used, null
  %until = select i1 %unknown, ptr %all, ptr %c.used
  %c.high = getelementptr i8, ptr %c, i64 16
  store ptr %until, ptr %c.high
  call void @wyve_pool_keep(ptr %c)
  %last = icmp eq ptr %before, %chunk
  br i1 %last, label %back, label %drop
back:
  store ptr %chunk, ptr %newest
  %c.end = getelementptr i8, ptr %chunk, i64 8
  %end = load ptr, ptr %c.end
  %s.end = getelementptr %wyve.pool, ptr %s, i64 0, i32 1
  store ptr %end, ptr %s.end
  ; how far that one was used, nobody has kept
  store ptr %end, ptr %high
  ret void
}
