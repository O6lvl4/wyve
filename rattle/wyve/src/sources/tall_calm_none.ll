; Where there are no vectors it is not worth it: this says that it cannot be done, and the loop as it is does it.
define internal i64 @wyve_packed_tall_calm(ptr nocapture readonly %x, i64 %n) nounwind alwaysinline {
start:
  ret i64 -9223372036854775808
}
