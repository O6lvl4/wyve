
; Memory where there is no system: what is between two places that the linker is told, in blocks side by side. See `bare.rt`.
;
; A block starts with 16 bytes: how long it is, with 1 added while it is in use, and how long the one before it is, or 0. Those that
; are free are in a list, and say in the next 16 bytes which one follows and which one is before. No two of them are side by side:
; what is given back is joined. At the very end is a block of no length that is always in use.
; There is one processor, and nothing that an interrupt calls gets here, so nobody else is in the middle of this.
@wyve_heap_start = external global [0 x i8]
@wyve_heap_end = external global [0 x i8]
@wyve_bare_free = internal global ptr null
@wyve_bare_ready = internal global i1 false

define internal void @wyve_bare_push(ptr %b) nounwind {
  %b.next = getelementptr i8, ptr %b, i64 16
  %b.prev = getelementptr i8, ptr %b, i64 24
  %first = load ptr, ptr @wyve_bare_free
  store ptr %first, ptr %b.next
  store ptr null, ptr %b.prev
  store ptr %b, ptr @wyve_bare_free
  %none = icmp eq ptr %first, null
  br i1 %none, label %done, label %link
link:
  %f.prev = getelementptr i8, ptr %first, i64 24
  store ptr %b, ptr %f.prev
  br label %done
done:
  ret void
}

define internal void @wyve_bare_unlink(ptr %b) nounwind {
  %b.next = getelementptr i8, ptr %b, i64 16
  %b.prev = getelementptr i8, ptr %b, i64 24
  %next = load ptr, ptr %b.next
  %prev = load ptr, ptr %b.prev
  %first = icmp eq ptr %prev, null
  %p.next = getelementptr i8, ptr %prev, i64 16
  %at = select i1 %first, ptr @wyve_bare_free, ptr %p.next
  store ptr %next, ptr %at
  %last = icmp eq ptr %next, null
  br i1 %last, label %done, label %link
link:
  %n.prev = getelementptr i8, ptr %next, i64 24
  store ptr %prev, ptr %n.prev
  br label %done
done:
  ret void
}

; a block that nobody uses any more, with what is free on both sides of it
define internal void @wyve_bare_release(ptr %b, i64 %size) nounwind {
  %next = getelementptr i8, ptr %b, i64 %size
  %n = load i64, ptr %next
  %n.used = trunc i64 %n to i1
  br i1 %n.used, label %before, label %join.next
join.next:
  call void @wyve_bare_unlink(ptr %next)
  %with.next = add i64 %size, %n
  br label %before
before:
  %s = phi i64 [ %size, %0 ], [ %with.next, %join.next ]
  %b.before = getelementptr i8, ptr %b, i64 8
  %p = load i64, ptr %b.before
  %none = icmp eq i64 %p, 0
  br i1 %none, label %done, label %look
look:
  %back = sub i64 0, %p
  %prev = getelementptr i8, ptr %b, i64 %back
  %ph = load i64, ptr %prev
  %p.used = trunc i64 %ph to i1
  br i1 %p.used, label %done, label %join.prev
join.prev:
  call void @wyve_bare_unlink(ptr %prev)
  %with.prev = add i64 %s, %p
  br label %done
done:
  %at = phi ptr [ %b, %before ], [ %b, %look ], [ %prev, %join.prev ]
  %all = phi i64 [ %s, %before ], [ %s, %look ], [ %with.prev, %join.prev ]
  store i64 %all, ptr %at
  %after = getelementptr i8, ptr %at, i64 %all
  %a.before = getelementptr i8, ptr %after, i64 8
  store i64 %all, ptr %a.before
  call void @wyve_bare_push(ptr %at)
  ret void
}

; a block of `size` is in use, but for what it has beyond `need`
define internal void @wyve_bare_trim(ptr %b, i64 %size, i64 %need) nounwind {
  %rest = sub i64 %size, %need
  %few = icmp ult i64 %rest, 32
  br i1 %few, label %whole, label %split
whole:
  %all = or i64 %size, 1
  store i64 %all, ptr %b
  ret void
split:
  %part = or i64 %need, 1
  store i64 %part, ptr %b
  %r = getelementptr i8, ptr %b, i64 %need
  %r.before = getelementptr i8, ptr %r, i64 8
  store i64 %need, ptr %r.before
  call void @wyve_bare_release(ptr %r, i64 %rest)
  ret void
}

; how long a block for `n` bytes is; 0 if there can be none
define internal i64 @wyve_bare_need(i64 %n) nounwind {
  %much = icmp ugt i64 %n, 1152921504606846976
  %more = add i64 %n, 31
  %up = and i64 %more, -16
  %least = call i64 @llvm.umax.i64(i64 %up, i64 32)
  %need = select i1 %much, i64 0, i64 %least
  ret i64 %need
}

define internal void @wyve_bare_start() nounwind noinline cold {
  store i1 true, ptr @wyve_bare_ready
  %s = ptrtoint ptr @wyve_heap_start to i64
  %e = ptrtoint ptr @wyve_heap_end to i64
  %s.more = add i64 %s, 15
  %from = and i64 %s.more, -16
  %to = and i64 %e, -16
  %least = add i64 %from, 48
  %none = icmp ult i64 %to, %least
  br i1 %none, label %done, label %fill
fill:
  %all = sub i64 %to, %from
  %size = sub i64 %all, 16
  %b = inttoptr i64 %from to ptr
  store i64 %size, ptr %b
  %b.before = getelementptr i8, ptr %b, i64 8
  store i64 0, ptr %b.before
  %end = getelementptr i8, ptr %b, i64 %size
  store i64 1, ptr %end
  %end.before = getelementptr i8, ptr %end, i64 8
  store i64 %size, ptr %end.before
  call void @wyve_bare_push(ptr %b)
  br label %done
done:
  ret void
}

; the smallest one that is long enough, so that the long ones stay
define internal ptr @wyve_bare_malloc(i64 %n) nounwind {
  %need = call i64 @wyve_bare_need(i64 %n)
  %never = icmp eq i64 %need, 0
  br i1 %never, label %nothing, label %ask
ask:
  %ready = load i1, ptr @wyve_bare_ready
  br i1 %ready, label %from, label %start
start:
  call void @wyve_bare_start()
  br label %from
from:
  %first = load ptr, ptr @wyve_bare_free
  br label %look
look:
  %b = phi ptr [ %first, %from ], [ %next, %on ]
  %best = phi ptr [ null, %from ], [ %better, %on ]
  %best.size = phi i64 [ -1, %from ], [ %better.size, %on ]
  %over = icmp eq ptr %b, null
  br i1 %over, label %found, label %one
one:
  %size = load i64, ptr %b
  %exact = icmp eq i64 %size, %need
  br i1 %exact, label %take, label %on
on:
  %fits = icmp uge i64 %size, %need
  %smaller = icmp ult i64 %size, %best.size
  %is = and i1 %fits, %smaller
  %better = select i1 %is, ptr %b, ptr %best
  %better.size = select i1 %is, i64 %size, i64 %best.size
  %b.next = getelementptr i8, ptr %b, i64 16
  %next = load ptr, ptr %b.next
  br label %look
found:
  %none = icmp eq ptr %best, null
  br i1 %none, label %nothing, label %take
take:
  %t = phi ptr [ %b, %one ], [ %best, %found ]
  %t.size = phi i64 [ %size, %one ], [ %best.size, %found ]
  call void @wyve_bare_unlink(ptr %t)
  call void @wyve_bare_trim(ptr %t, i64 %t.size, i64 %need)
  %p = getelementptr i8, ptr %t, i64 16
  ret ptr %p
nothing:
  ret ptr null
}

define internal ptr @wyve_bare_calloc(i64 %m, i64 %n) nounwind {
  %both = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %m, i64 %n)
  %much = extractvalue {i64, i1} %both, 1
  br i1 %much, label %nothing, label %make
make:
  %size = extractvalue {i64, i1} %both, 0
  %p = call ptr @wyve_bare_malloc(i64 %size)
  %none = icmp eq ptr %p, null
  br i1 %none, label %nothing, label %clear
clear:
  call void @llvm.memset.p0.i64(ptr align 16 %p, i8 0, i64 %size, i1 false)
  ret ptr %p
nothing:
  ret ptr null
}

; what is given back twice stops the program
define internal void @wyve_bare_free_(ptr %p) nounwind {
  %none = icmp eq ptr %p, null
  br i1 %none, label %done, label %look
look:
  %b = getelementptr i8, ptr %p, i64 -16
  %h = load i64, ptr %b
  %used = trunc i64 %h to i1
  br i1 %used, label %give, label %trap
give:
  %size = sub i64 %h, 1
  call void @wyve_bare_release(ptr %b, i64 %size)
  br label %done
done:
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

define internal ptr @wyve_bare_realloc(ptr %p, i64 %n) nounwind {
  %none = icmp eq ptr %p, null
  br i1 %none, label %new, label %old
new:
  %fresh = call ptr @wyve_bare_malloc(i64 %n)
  ret ptr %fresh
old:
  %need = call i64 @wyve_bare_need(i64 %n)
  %never = icmp eq i64 %need, 0
  br i1 %never, label %nothing, label %has
has:
  %b = getelementptr i8, ptr %p, i64 -16
  %h = load i64, ptr %b
  %size = and i64 %h, -16
  %enough = icmp uge i64 %size, %need
  br i1 %enough, label %stay, label %look
stay:
  ret ptr %p
look:
  %next = getelementptr i8, ptr %b, i64 %size
  %nh = load i64, ptr %next
  %n.used = trunc i64 %nh to i1
  br i1 %n.used, label %move, label %beside
beside:
  %both = add i64 %size, %nh
  %fits = icmp uge i64 %both, %need
  br i1 %fits, label %join, label %move
join:
  call void @wyve_bare_unlink(ptr %next)
  %after = getelementptr i8, ptr %b, i64 %both
  %a.before = getelementptr i8, ptr %after, i64 8
  store i64 %both, ptr %a.before
  call void @wyve_bare_trim(ptr %b, i64 %both, i64 %need)
  ret ptr %p
move:
  %q = call ptr @wyve_bare_malloc(i64 %n)
  %full = icmp eq ptr %q, null
  br i1 %full, label %nothing, label %copy
copy:
  %bytes = sub i64 %size, 16
  call void @llvm.memcpy.p0.p0.i64(ptr align 16 %q, ptr align 16 %p, i64 %bytes, i1 false)
  call void @wyve_bare_free_(ptr %p)
  ret ptr %q
nothing:
  ret ptr null
}

; The smallest block that has room from an even enough place on. What is in front of that place becomes a block of its own, and is free.
define internal i32 @wyve_bare_posix_memalign(ptr %out, i64 %align, i64 %n) nounwind {
  %need = call i64 @wyve_bare_need(i64 %n)
  %never = icmp eq i64 %need, 0
  br i1 %never, label %nothing, label %ask
ask:
  %mask = sub i64 %align, 1
  %ready = load i1, ptr @wyve_bare_ready
  br i1 %ready, label %from, label %start
start:
  call void @wyve_bare_start()
  br label %from
from:
  %first = load ptr, ptr @wyve_bare_free
  br label %look
look:
  %c = phi ptr [ %first, %from ], [ %c.after, %one ]
  %b = phi ptr [ null, %from ], [ %b.now, %one ]
  %size = phi i64 [ -1, %from ], [ %size.now, %one ]
  %lead = phi i64 [ 0, %from ], [ %lead.now, %one ]
  %over = icmp eq ptr %c, null
  br i1 %over, label %found, label %one
one:
  %c.size = load i64, ptr %c
  %c.at = ptrtoint ptr %c to i64
  %a = add i64 %c.at, 16
  %back = sub i64 0, %a
  %off = and i64 %back, %mask
  ; a block has 32 bytes or more
  %zero = icmp eq i64 %off, 0
  %few = icmp ult i64 %off, 32
  %off.more = add i64 %off, %align
  %lead.some = select i1 %few, i64 %off.more, i64 %off
  %c.lead = select i1 %zero, i64 0, i64 %lead.some
  %over.lead = icmp ugt i64 %c.size, %c.lead
  %rest = sub i64 %c.size, %c.lead
  %enough = icmp uge i64 %rest, %need
  %fits = and i1 %over.lead, %enough
  %smaller = icmp ult i64 %c.size, %size
  %is = and i1 %fits, %smaller
  %b.now = select i1 %is, ptr %c, ptr %b
  %size.now = select i1 %is, i64 %c.size, i64 %size
  %lead.now = select i1 %is, i64 %c.lead, i64 %lead
  %c.next = getelementptr i8, ptr %c, i64 16
  %c.after = load ptr, ptr %c.next
  br label %look
found:
  %none = icmp eq ptr %b, null
  br i1 %none, label %nothing, label %place
place:
  call void @wyve_bare_unlink(ptr %b)
  %t = getelementptr i8, ptr %b, i64 %lead
  %t.size = sub i64 %size, %lead
  %even = icmp eq i64 %lead, 0
  br i1 %even, label %fine, label %split
split:
  %t.used = or i64 %t.size, 1
  store i64 %t.used, ptr %t
  %t.before = getelementptr i8, ptr %t, i64 8
  store i64 %lead, ptr %t.before
  %after = getelementptr i8, ptr %t, i64 %t.size
  %a.before = getelementptr i8, ptr %after, i64 8
  store i64 %t.size, ptr %a.before
  call void @wyve_bare_release(ptr %b, i64 %lead)
  br label %fine
fine:
  call void @wyve_bare_trim(ptr %t, i64 %t.size, i64 %need)
  %p = getelementptr i8, ptr %t, i64 16
  store ptr %p, ptr %out
  ret i32 0
nothing:
  ret i32 12
}
