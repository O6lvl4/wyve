
; e to the power of x, in steps that every machine does alike: x is k times the logarithm of 2 and a rest,
; the rest goes through a polynomial, and 2^k is made of two factors, so that results near 0 come out right
define internal float @wyve_expf(float %x) nounwind alwaysinline {
  %under = fcmp olt float %x, 0xC05A000000000000
  %y0 = select i1 %under, float 0xC05A000000000000, float %x
  %over = fcmp ogt float %y0, 0x4056400000000000
  %y = select i1 %over, float 0x4056400000000000, float %y0
  %t = call float @llvm.fma.f32(float %y, float 0x3FF7154760000000, float 0x4168000000000000)
  %k = fsub float %t, 0x4168000000000000
  %r0 = call float @llvm.fma.f32(float %k, float 0xBFE62E4000000000, float %y)
  %r = call float @llvm.fma.f32(float %k, float 0xBEB7F7D1C0000000, float %r0)
  %z = fmul float %r, %r
  %q0 = call float @llvm.fma.f32(float %r, float 0x3F81239F00000000, float 0x3FA5558F20000000)
  %q1 = call float @llvm.fma.f32(float %r, float 0x3FC5554920000000, float 0x3FDFFFFFC0000000)
  %q2 = call float @llvm.fma.f32(float %z, float 0x3F56A244E0000000, float %q0)
  %q3 = call float @llvm.fma.f32(float %z, float %q1, float %r)
  %w = fmul float %z, %z
  %q4 = call float @llvm.fma.f32(float %w, float %q2, float %q3)
  %p0 = fadd float %q4, 0x3FF0000000000000
  %bits = bitcast float %t to i32
  %n = sub i32 %bits, 1262485504
  %h = ashr i32 %n, 1
  %g = sub i32 %n, %h
  %h1 = add i32 %h, 127
  %g1 = add i32 %g, 127
  %h2 = shl i32 %h1, 23
  %g2 = shl i32 %g1, 23
  %a = bitcast i32 %h2 to float
  %b = bitcast i32 %g2 to float
  %s = fmul float %p0, %a
  %e = fmul float %s, %b
  ret float %e
}
