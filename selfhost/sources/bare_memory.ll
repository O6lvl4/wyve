
; What a compiler takes for granted, as every library of C has it. One that the board brings along goes first: these are `weak`.
define weak ptr @memset(ptr %to, i32 %value, i64 %n) nounwind "no-builtins" {
  %byte = trunc i32 %value to i8
  %wide = zext i8 %byte to i64
  %word = mul i64 %wide, 72340172838076673
  %a = ptrtoint ptr %to to i64
  %off = and i64 %a, 7
  %even = icmp eq i64 %off, 0
  %words = and i64 %n, -8
  %most = select i1 %even, i64 %words, i64 0
  br label %long
long:
  %i = phi i64 [ 0, %0 ], [ %i.next, %eight ]
  %more = icmp ult i64 %i, %most
  br i1 %more, label %eight, label %short
eight:
  %p = getelementptr i8, ptr %to, i64 %i
  store i64 %word, ptr %p, align 8
  %i.next = add i64 %i, 8
  br label %long
short:
  %j = phi i64 [ %i, %long ], [ %j.next, %one ]
  %left = icmp ult i64 %j, %n
  br i1 %left, label %one, label %done
one:
  %q = getelementptr i8, ptr %to, i64 %j
  store i8 %byte, ptr %q
  %j.next = add i64 %j, 1
  br label %short
done:
  ret ptr %to
}

define weak ptr @memcpy(ptr %to, ptr %from, i64 %n) nounwind "no-builtins" {
  %a = ptrtoint ptr %to to i64
  %b = ptrtoint ptr %from to i64
  %both = or i64 %a, %b
  %off = and i64 %both, 7
  %even = icmp eq i64 %off, 0
  %words = and i64 %n, -8
  %most = select i1 %even, i64 %words, i64 0
  br label %long
long:
  %i = phi i64 [ 0, %0 ], [ %i.next, %eight ]
  %more = icmp ult i64 %i, %most
  br i1 %more, label %eight, label %short
eight:
  %p = getelementptr i8, ptr %from, i64 %i
  %x = load i64, ptr %p, align 8
  %q = getelementptr i8, ptr %to, i64 %i
  store i64 %x, ptr %q, align 8
  %i.next = add i64 %i, 8
  br label %long
short:
  %j = phi i64 [ %i, %long ], [ %j.next, %one ]
  %left = icmp ult i64 %j, %n
  br i1 %left, label %one, label %done
one:
  %r = getelementptr i8, ptr %from, i64 %j
  %y = load i8, ptr %r
  %s = getelementptr i8, ptr %to, i64 %j
  store i8 %y, ptr %s
  %j.next = add i64 %j, 1
  br label %short
done:
  ret ptr %to
}

; forward if that does not write over what is still to be read, and else from the end
define weak ptr @memmove(ptr %to, ptr %from, i64 %n) nounwind "no-builtins" {
  %a = ptrtoint ptr %to to i64
  %b = ptrtoint ptr %from to i64
  %apart = sub i64 %a, %b
  %forward = icmp uge i64 %apart, %n
  br i1 %forward, label %up, label %down
up:
  %i = phi i64 [ 0, %0 ], [ %i.next, %up.one ]
  %more = icmp ult i64 %i, %n
  br i1 %more, label %up.one, label %done
up.one:
  %p = getelementptr i8, ptr %from, i64 %i
  %x = load i8, ptr %p
  %q = getelementptr i8, ptr %to, i64 %i
  store i8 %x, ptr %q
  %i.next = add i64 %i, 1
  br label %up
down:
  %j = phi i64 [ %n, %0 ], [ %j.next, %down.one ]
  %left = icmp ne i64 %j, 0
  br i1 %left, label %down.one, label %done
down.one:
  %j.next = sub i64 %j, 1
  %r = getelementptr i8, ptr %from, i64 %j.next
  %y = load i8, ptr %r
  %s = getelementptr i8, ptr %to, i64 %j.next
  store i8 %y, ptr %s
  br label %down
done:
  ret ptr %to
}

define weak i32 @memcmp(ptr %a, ptr %b, i64 %n) nounwind "no-builtins" {
  br label %next
next:
  %i = phi i64 [ 0, %0 ], [ %i.next, %same ]
  %more = icmp ult i64 %i, %n
  br i1 %more, label %one, label %equal
one:
  %p = getelementptr i8, ptr %a, i64 %i
  %q = getelementptr i8, ptr %b, i64 %i
  %x = load i8, ptr %p
  %y = load i8, ptr %q
  %is = icmp eq i8 %x, %y
  br i1 %is, label %same, label %differ
same:
  %i.next = add i64 %i, 1
  br label %next
differ:
  %x.w = zext i8 %x to i32
  %y.w = zext i8 %y to i32
  %d = sub i32 %x.w, %y.w
  ret i32 %d
equal:
  ret i32 0
}

define weak ptr @memchr(ptr %a, i32 %value, i64 %n) nounwind "no-builtins" {
  %byte = trunc i32 %value to i8
  br label %next
next:
  %i = phi i64 [ 0, %0 ], [ %i.next, %other ]
  %more = icmp ult i64 %i, %n
  br i1 %more, label %one, label %none
one:
  %p = getelementptr i8, ptr %a, i64 %i
  %x = load i8, ptr %p
  %is = icmp eq i8 %x, %byte
  br i1 %is, label %found, label %other
other:
  %i.next = add i64 %i, 1
  br label %next
found:
  ret ptr %p
none:
  ret ptr null
}
