  br i1 %is, label %yes, label %ask
ask:
  ; large arrays have places of their own, outside of the chunks: as long as there is one somewhere, those since then count too
  %many = load atomic i64, ptr @wyve_pool_placed monotonic, align 8
  %none = icmp eq i64 %many, 0
  br i1 %none, label %no, label %look
look:
  %o = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool_outside)
  %more = load i64, ptr %o
  %all = add i64 %more, %used
  %large = icmp ugt i64 %all, 65536
  br i1 %large, label %clear, label %no
clear:
  store i64 0, ptr %o
  br label %yes
yes:
  ret i1 true
no:
  ret i1 false
