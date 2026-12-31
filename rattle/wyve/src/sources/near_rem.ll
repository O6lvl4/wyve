
; what is left of a division of a number that is known to fit 32 bits. In 64 bits it is as fast as in 32 where vectors have 16 bytes, or faster
define internal i64 @wyve_near_srem(i64 %a, i64 %b) nounwind alwaysinline {
  %r = srem i64 %a, %b
  ret i64 %r
}

define internal i64 @wyve_near_urem(i64 %a, i64 %b) nounwind alwaysinline {
  %r = urem i64 %a, %b
  ret i64 %r
}
