
; CRC-32C of `n` bytes, on from another sum, by the instruction that an x86 has for it: 2^32 more than the sum, or 0 if this processor has none.
; It waits for the one before, so three parts of 8 KB are worked out side by side; `times` puts zeros behind a sum as if they had been read.
; What the sum is says `Data.wyv`.
@wyve_crc32c_said = internal global i32 0, align 4

define internal i64 @wyve_crc32c_sum(i32 %0, ptr nocapture readonly %1, i64 %2) nounwind {
  %4 = load atomic i32, ptr @wyve_crc32c_said monotonic, align 4
  %5 = icmp eq i32 %4, 0
  br i1 %5, label %6, label %10

6:
  %7 = tail call fastcc i32 @wyve_crc32c_asks() nounwind
  %8 = icmp eq i32 %7, 0
  %9 = select i1 %8, i32 1, i32 2
  store atomic i32 %9, ptr @wyve_crc32c_said monotonic, align 4
  br label %10

10:
  %11 = phi i32 [ %4, %3 ], [ %9, %6 ]
  %12 = icmp eq i32 %11, 2
  br i1 %12, label %13, label %17

13:
  %14 = tail call fastcc i32 @wyve_crc32c_all(i32 %0, ptr %1, i64 %2) nounwind
  %15 = zext i32 %14 to i64
  %16 = or disjoint i64 %15, 4294967296
  br label %17

17:
  %18 = phi i64 [ %16, %13 ], [ 0, %10 ]
  ret i64 %18
}

define internal fastcc i32 @wyve_crc32c_all(i32 %0, ptr nocapture readonly %1, i64 %2) nounwind noinline "target-features"="+crc32,+sse4.1,+sse4.2,+ssse3" {
  %4 = icmp ugt i64 %2, 24575
  br i1 %4, label %37, label %5

5:
  %6 = phi i64 [ %2, %3 ], [ %103, %98 ]
  %7 = phi ptr [ %1, %3 ], [ %102, %98 ]
  %8 = phi i32 [ %0, %3 ], [ %101, %98 ]
  %9 = icmp ugt i64 %6, 7
  br i1 %9, label %10, label %131

10:
  %11 = add nsw i64 %6, -8
  %12 = lshr i64 %11, 3
  %13 = add nuw nsw i64 %12, 1
  %14 = and i64 %13, 7
  %15 = icmp eq i64 %14, 0
  br i1 %15, label %29, label %16

16:
  %17 = phi i32 [ %24, %16 ], [ %8, %10 ]
  %18 = phi ptr [ %25, %16 ], [ %7, %10 ]
  %19 = phi i64 [ %26, %16 ], [ %6, %10 ]
  %20 = phi i64 [ %27, %16 ], [ 0, %10 ]
  %21 = load i64, ptr %18, align 1
  %22 = zext i32 %17 to i64
  %23 = tail call i64 @llvm.x86.sse42.crc32.64.64(i64 %22, i64 %21)
  %24 = trunc i64 %23 to i32
  %25 = getelementptr inbounds i8, ptr %18, i64 8
  %26 = add nsw i64 %19, -8
  %27 = add i64 %20, 1
  %28 = icmp eq i64 %27, %14
  br i1 %28, label %29, label %16

29:
  %30 = phi i32 [ %8, %10 ], [ %24, %16 ]
  %31 = phi ptr [ %7, %10 ], [ %25, %16 ]
  %32 = phi i64 [ %6, %10 ], [ %26, %16 ]
  %33 = phi i32 [ undef, %10 ], [ %24, %16 ]
  %34 = phi ptr [ undef, %10 ], [ %25, %16 ]
  %35 = phi i64 [ undef, %10 ], [ %26, %16 ]
  %36 = icmp ult i64 %11, 56
  br i1 %36, label %131, label %156

37:
  %38 = phi i32 [ %101, %98 ], [ %0, %3 ]
  %39 = phi ptr [ %102, %98 ], [ %1, %3 ]
  %40 = phi i64 [ %103, %98 ], [ %2, %3 ]
  %41 = zext i32 %38 to i64
  %42 = getelementptr inbounds i8, ptr %39, i64 8192
  %43 = getelementptr inbounds i8, ptr %39, i64 16384
  br label %105

44:
  %45 = trunc i64 %126 to i32
  br label %46

46:
  %47 = phi i32 [ 0, %44 ], [ %69, %46 ]
  %48 = phi i32 [ 0, %44 ], [ %62, %46 ]
  %49 = phi i32 [ -1085975959, %44 ], [ %68, %46 ]
  %50 = phi i32 [ %45, %44 ], [ %63, %46 ]
  %51 = icmp slt i32 %50, 0
  %52 = select i1 %51, i32 %49, i32 0
  %53 = xor i32 %52, %48
  %54 = lshr i32 %49, 1
  %55 = and i32 %49, 1
  %56 = icmp eq i32 %55, 0
  %57 = select i1 %56, i32 0, i32 -2097792136
  %58 = xor i32 %57, %54
  %59 = and i32 %50, 1073741824
  %60 = icmp eq i32 %59, 0
  %61 = select i1 %60, i32 0, i32 %58
  %62 = xor i32 %61, %53
  %63 = shl i32 %50, 2
  %64 = lshr i32 %58, 1
  %65 = and i32 %49, 2
  %66 = icmp eq i32 %65, 0
  %67 = select i1 %66, i32 0, i32 -2097792136
  %68 = xor i32 %67, %64
  %69 = add nuw nsw i32 %47, 2
  %70 = icmp eq i32 %69, 32
  br i1 %70, label %71, label %46

71:
  %72 = trunc i64 %127 to i32
  br label %73

73:
  %74 = phi i32 [ 0, %71 ], [ %96, %73 ]
  %75 = phi i32 [ 0, %71 ], [ %89, %73 ]
  %76 = phi i32 [ 675681636, %71 ], [ %95, %73 ]
  %77 = phi i32 [ %72, %71 ], [ %90, %73 ]
  %78 = icmp slt i32 %77, 0
  %79 = select i1 %78, i32 %76, i32 0
  %80 = xor i32 %79, %75
  %81 = lshr i32 %76, 1
  %82 = and i32 %76, 1
  %83 = icmp eq i32 %82, 0
  %84 = select i1 %83, i32 0, i32 -2097792136
  %85 = xor i32 %84, %81
  %86 = and i32 %77, 1073741824
  %87 = icmp eq i32 %86, 0
  %88 = select i1 %87, i32 0, i32 %85
  %89 = xor i32 %88, %80
  %90 = shl i32 %77, 2
  %91 = lshr i32 %85, 1
  %92 = and i32 %76, 2
  %93 = icmp eq i32 %92, 0
  %94 = select i1 %93, i32 0, i32 -2097792136
  %95 = xor i32 %94, %91
  %96 = add nuw nsw i32 %74, 2
  %97 = icmp eq i32 %96, 32
  br i1 %97, label %98, label %73

98:
  %99 = trunc i64 %128 to i32
  %100 = xor i32 %62, %99
  %101 = xor i32 %100, %89
  %102 = getelementptr inbounds i8, ptr %39, i64 24576
  %103 = add i64 %40, -24576
  %104 = icmp ugt i64 %103, 24575
  br i1 %104, label %37, label %5

105:
  %106 = phi i64 [ %41, %37 ], [ %126, %105 ]
  %107 = phi i64 [ 0, %37 ], [ %129, %105 ]
  %108 = phi i64 [ 0, %37 ], [ %128, %105 ]
  %109 = phi i64 [ 0, %37 ], [ %127, %105 ]
  %110 = getelementptr inbounds i8, ptr %39, i64 %107
  %111 = load i64, ptr %110, align 1
  %112 = getelementptr inbounds i8, ptr %42, i64 %107
  %113 = load i64, ptr %112, align 1
  %114 = getelementptr inbounds i8, ptr %43, i64 %107
  %115 = load i64, ptr %114, align 1
  %116 = tail call i64 @llvm.x86.sse42.crc32.64.64(i64 %106, i64 %111)
  %117 = tail call i64 @llvm.x86.sse42.crc32.64.64(i64 %109, i64 %113)
  %118 = tail call i64 @llvm.x86.sse42.crc32.64.64(i64 %108, i64 %115)
  %119 = or disjoint i64 %107, 8
  %120 = getelementptr inbounds i8, ptr %39, i64 %119
  %121 = load i64, ptr %120, align 1
  %122 = getelementptr inbounds i8, ptr %42, i64 %119
  %123 = load i64, ptr %122, align 1
  %124 = getelementptr inbounds i8, ptr %43, i64 %119
  %125 = load i64, ptr %124, align 1
  %126 = tail call i64 @llvm.x86.sse42.crc32.64.64(i64 %116, i64 %121)
  %127 = tail call i64 @llvm.x86.sse42.crc32.64.64(i64 %117, i64 %123)
  %128 = tail call i64 @llvm.x86.sse42.crc32.64.64(i64 %118, i64 %125)
  %129 = add nuw nsw i64 %107, 16
  %130 = icmp ult i64 %119, 8184
  br i1 %130, label %105, label %44

131:
  %132 = phi i64 [ %6, %5 ], [ %35, %29 ], [ %186, %156 ]
  %133 = phi ptr [ %7, %5 ], [ %34, %29 ], [ %185, %156 ]
  %134 = phi i32 [ %8, %5 ], [ %33, %29 ], [ %184, %156 ]
  %135 = icmp eq i64 %132, 0
  br i1 %135, label %218, label %136

136:
  %137 = and i64 %132, 7
  %138 = icmp eq i64 %137, 0
  br i1 %138, label %150, label %139

139:
  %140 = phi i32 [ %146, %139 ], [ %134, %136 ]
  %141 = phi ptr [ %144, %139 ], [ %133, %136 ]
  %142 = phi i64 [ %147, %139 ], [ %132, %136 ]
  %143 = phi i64 [ %148, %139 ], [ 0, %136 ]
  %144 = getelementptr inbounds i8, ptr %141, i64 1
  %145 = load i8, ptr %141, align 1
  %146 = tail call i32 @llvm.x86.sse42.crc32.32.8(i32 %140, i8 %145)
  %147 = add nsw i64 %142, -1
  %148 = add i64 %143, 1
  %149 = icmp eq i64 %148, %137
  br i1 %149, label %150, label %139

150:
  %151 = phi i32 [ undef, %136 ], [ %146, %139 ]
  %152 = phi i32 [ %134, %136 ], [ %146, %139 ]
  %153 = phi ptr [ %133, %136 ], [ %144, %139 ]
  %154 = phi i64 [ %132, %136 ], [ %147, %139 ]
  %155 = icmp ult i64 %132, 8
  br i1 %155, label %218, label %188

156:
  %157 = phi i32 [ %184, %156 ], [ %30, %29 ]
  %158 = phi ptr [ %185, %156 ], [ %31, %29 ]
  %159 = phi i64 [ %186, %156 ], [ %32, %29 ]
  %160 = load i64, ptr %158, align 1
  %161 = zext i32 %157 to i64
  %162 = tail call i64 @llvm.x86.sse42.crc32.64.64(i64 %161, i64 %160)
  %163 = getelementptr inbounds i8, ptr %158, i64 8
  %164 = load i64, ptr %163, align 1
  %165 = tail call i64 @llvm.x86.sse42.crc32.64.64(i64 %162, i64 %164)
  %166 = getelementptr inbounds i8, ptr %158, i64 16
  %167 = load i64, ptr %166, align 1
  %168 = tail call i64 @llvm.x86.sse42.crc32.64.64(i64 %165, i64 %167)
  %169 = getelementptr inbounds i8, ptr %158, i64 24
  %170 = load i64, ptr %169, align 1
  %171 = tail call i64 @llvm.x86.sse42.crc32.64.64(i64 %168, i64 %170)
  %172 = getelementptr inbounds i8, ptr %158, i64 32
  %173 = load i64, ptr %172, align 1
  %174 = tail call i64 @llvm.x86.sse42.crc32.64.64(i64 %171, i64 %173)
  %175 = getelementptr inbounds i8, ptr %158, i64 40
  %176 = load i64, ptr %175, align 1
  %177 = tail call i64 @llvm.x86.sse42.crc32.64.64(i64 %174, i64 %176)
  %178 = getelementptr inbounds i8, ptr %158, i64 48
  %179 = load i64, ptr %178, align 1
  %180 = tail call i64 @llvm.x86.sse42.crc32.64.64(i64 %177, i64 %179)
  %181 = getelementptr inbounds i8, ptr %158, i64 56
  %182 = load i64, ptr %181, align 1
  %183 = tail call i64 @llvm.x86.sse42.crc32.64.64(i64 %180, i64 %182)
  %184 = trunc i64 %183 to i32
  %185 = getelementptr inbounds i8, ptr %158, i64 64
  %186 = add nsw i64 %159, -64
  %187 = icmp ugt i64 %186, 7
  br i1 %187, label %156, label %131

188:
  %189 = phi i32 [ %215, %188 ], [ %152, %150 ]
  %190 = phi ptr [ %213, %188 ], [ %153, %150 ]
  %191 = phi i64 [ %216, %188 ], [ %154, %150 ]
  %192 = getelementptr inbounds i8, ptr %190, i64 1
  %193 = load i8, ptr %190, align 1
  %194 = tail call i32 @llvm.x86.sse42.crc32.32.8(i32 %189, i8 %193)
  %195 = getelementptr inbounds i8, ptr %190, i64 2
  %196 = load i8, ptr %192, align 1
  %197 = tail call i32 @llvm.x86.sse42.crc32.32.8(i32 %194, i8 %196)
  %198 = getelementptr inbounds i8, ptr %190, i64 3
  %199 = load i8, ptr %195, align 1
  %200 = tail call i32 @llvm.x86.sse42.crc32.32.8(i32 %197, i8 %199)
  %201 = getelementptr inbounds i8, ptr %190, i64 4
  %202 = load i8, ptr %198, align 1
  %203 = tail call i32 @llvm.x86.sse42.crc32.32.8(i32 %200, i8 %202)
  %204 = getelementptr inbounds i8, ptr %190, i64 5
  %205 = load i8, ptr %201, align 1
  %206 = tail call i32 @llvm.x86.sse42.crc32.32.8(i32 %203, i8 %205)
  %207 = getelementptr inbounds i8, ptr %190, i64 6
  %208 = load i8, ptr %204, align 1
  %209 = tail call i32 @llvm.x86.sse42.crc32.32.8(i32 %206, i8 %208)
  %210 = getelementptr inbounds i8, ptr %190, i64 7
  %211 = load i8, ptr %207, align 1
  %212 = tail call i32 @llvm.x86.sse42.crc32.32.8(i32 %209, i8 %211)
  %213 = getelementptr inbounds i8, ptr %190, i64 8
  %214 = load i8, ptr %210, align 1
  %215 = tail call i32 @llvm.x86.sse42.crc32.32.8(i32 %212, i8 %214)
  %216 = add nsw i64 %191, -8
  %217 = icmp eq i64 %216, 0
  br i1 %217, label %218, label %188

218:
  %219 = phi i32 [ %134, %131 ], [ %151, %150 ], [ %215, %188 ]
  ret i32 %219
}

define internal fastcc i32 @wyve_crc32c_asks() nounwind noinline {
  %1 = tail call { i32, i32, i32, i32 } asm "  xchgq  %rbx,${1:q}\0A  cpuid\0A  xchgq  %rbx,${1:q}", "={ax},=r,={cx},={dx},0,~{dirflag},~{fpsr},~{flags}"(i32 1) nounwind
  %2 = extractvalue { i32, i32, i32, i32 } %1, 2
  %3 = and i32 %2, 1573376
  %4 = icmp eq i32 %3, 1573376
  %5 = zext i1 %4 to i32
  ret i32 %5
}

declare i64 @llvm.x86.sse42.crc32.64.64(i64, i64) nounwind

declare i32 @llvm.x86.sse42.crc32.32.8(i32, i8) nounwind

; The sum at `c` goes on over `n` bytes. The result is how many were done: all, or 0.
define internal i64 @wyve_crc32c(ptr %c, i64 %one, ptr %p, i64 %n) nounwind {
  %had = load i32, ptr %c
  %r = call i64 @wyve_crc32c_sum(i32 %had, ptr %p, i64 %n)
  %none = icmp eq i64 %r, 0
  br i1 %none, label %out, label %put
put:
  %sum = trunc i64 %r to i32
  store i32 %sum, ptr %c
  ret i64 %n
out:
  ret i64 0
}
