
; the same with vectors of 32 bytes: LLVM works out several at once in 32 bits, and one at a time in 64
define internal i64 @wyve_near_srem_short(i64 %a, i64 %b) nounwind alwaysinline {
  %x = trunc i64 %a to i32
  %y = trunc i64 %b to i32
  %r = srem i32 %x, %y
  %w = sext i32 %r to i64
  ret i64 %w
}

define internal i64 @wyve_near_urem_short(i64 %a, i64 %b) nounwind alwaysinline {
  %x = trunc i64 %a to i32
  %y = trunc i64 %b to i32
  %r = urem i32 %x, %y
  %w = zext i32 %r to i64
  ret i64 %w
}
