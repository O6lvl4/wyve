;;;; @llvm.trap
declare void @llvm.trap()
;;;; @llvm.assume
declare void @llvm.assume(i1)
;;;; @llvm.memset.p0.i64
declare void @llvm.memset.p0.i64(ptr nocapture writeonly, i8, i64, i1 immarg)
;;;; @llvm.memcpy.p0.p0.i64
declare void @llvm.memcpy.p0.p0.i64(ptr noalias nocapture writeonly, ptr noalias nocapture readonly, i64, i1 immarg)
;;;; @llvm.fma.f32
declare float @llvm.fma.f32(float, float, float)
;;;; @llvm.fma.f64
declare double @llvm.fma.f64(double, double, double)
;;;; @llvm.sqrt.f32
declare float @llvm.sqrt.f32(float)
;;;; @llvm.sqrt.f64
declare double @llvm.sqrt.f64(double)
;;;; @llvm.floor.f32
declare float @llvm.floor.f32(float)
;;;; @llvm.floor.f64
declare double @llvm.floor.f64(double)
;;;; @llvm.ceil.f32
declare float @llvm.ceil.f32(float)
;;;; @llvm.ceil.f64
declare double @llvm.ceil.f64(double)
;;;; @llvm.trunc.f32
declare float @llvm.trunc.f32(float)
;;;; @llvm.trunc.f64
declare double @llvm.trunc.f64(double)
;;;; @llvm.round.f32
declare float @llvm.round.f32(float)
;;;; @llvm.round.f64
declare double @llvm.round.f64(double)
;;;; @llvm.fabs.f32
declare float @llvm.fabs.f32(float)
;;;; @llvm.fabs.f64
declare double @llvm.fabs.f64(double)
;;;; @llvm.copysign.f32
declare float @llvm.copysign.f32(float, float)
;;;; @llvm.copysign.f64
declare double @llvm.copysign.f64(double, double)
;;;; @llvm.abs.i32
declare i32 @llvm.abs.i32(i32, i1 immarg)
;;;; @llvm.abs.i64
declare i64 @llvm.abs.i64(i64, i1 immarg)
;;;; @llvm.smin.i32
declare i32 @llvm.smin.i32(i32, i32)
;;;; @llvm.smin.i64
declare i64 @llvm.smin.i64(i64, i64)
;;;; @llvm.smax.i32
declare i32 @llvm.smax.i32(i32, i32)
;;;; @llvm.smax.i64
declare i64 @llvm.smax.i64(i64, i64)
;;;; @llvm.umin.i8
declare i8 @llvm.umin.i8(i8, i8)
;;;; @llvm.umax.i8
declare i8 @llvm.umax.i8(i8, i8)
;;;; @llvm.threadlocal.address.p0
declare nonnull ptr @llvm.threadlocal.address.p0(ptr nonnull)
;;;; @posix_memalign
declare i32 @posix_memalign(ptr, i64, i64)
;;;; @llvm.umax.i64
declare i64 @llvm.umax.i64(i64, i64)
;;;; @llvm.bswap.i32
declare i32 @llvm.bswap.i32(i32)
;;;; @llvm.bswap.i64
declare i64 @llvm.bswap.i64(i64)
;;;; @calloc
declare noalias ptr @calloc(i64, i64)
;;;; @malloc
declare noalias ptr @malloc(i64)
;;;; @memcmp
declare i32 @memcmp(ptr nocapture, ptr nocapture, i64) nounwind readonly
;;;; @signal
declare ptr @signal(i32, ptr) nounwind
;;;; @llvm.umax.i32
declare i32 @llvm.umax.i32(i32, i32)
;;;; @madvise
declare i32 @madvise(ptr, i64, i32) nounwind
;;;; @free
declare void @free(ptr)
;;;; @write
declare i64 @write(i32, ptr, i64)
;;;; @llvm.sadd.with.overflow.i32
declare {i32, i1} @llvm.sadd.with.overflow.i32(i32, i32)
;;;; @llvm.uadd.with.overflow.i64
declare {i64, i1} @llvm.uadd.with.overflow.i64(i64, i64)
;;;; @llvm.sadd.with.overflow.i64
declare {i64, i1} @llvm.sadd.with.overflow.i64(i64, i64)
;;;; @llvm.ssub.with.overflow.i32
declare {i32, i1} @llvm.ssub.with.overflow.i32(i32, i32)
;;;; @llvm.usub.with.overflow.i64
declare {i64, i1} @llvm.usub.with.overflow.i64(i64, i64)
;;;; @llvm.ssub.with.overflow.i64
declare {i64, i1} @llvm.ssub.with.overflow.i64(i64, i64)
;;;; @llvm.smul.with.overflow.i32
declare {i32, i1} @llvm.smul.with.overflow.i32(i32, i32)
;;;; @llvm.umul.with.overflow.i64
declare {i64, i1} @llvm.umul.with.overflow.i64(i64, i64)
;;;; @llvm.smul.with.overflow.i64
declare {i64, i1} @llvm.smul.with.overflow.i64(i64, i64)
;;;; @llvm.aarch64.sme.cntsw
declare i64 @llvm.aarch64.sme.cntsw()
;;;; @llvm.usub.sat.i64
declare i64 @llvm.usub.sat.i64(i64, i64)
;;;; @llvm.umin.i64
declare i64 @llvm.umin.i64(i64, i64)
;;;; @llvm.aarch64.sve.whilelo.nxv4i1.i64
declare <vscale x 4 x i1> @llvm.aarch64.sve.whilelo.nxv4i1.i64(i64, i64)
;;;; @llvm.aarch64.sve.ld1.nxv4f32
declare <vscale x 4 x float> @llvm.aarch64.sve.ld1.nxv4f32(<vscale x 4 x i1>, ptr)
;;;; @llvm.aarch64.sve.st1.nxv4f32
declare void @llvm.aarch64.sve.st1.nxv4f32(<vscale x 4 x float>, <vscale x 4 x i1>, ptr)
;;;; @llvm.aarch64.sve.whilelo.c32
declare target("aarch64.svcount") @llvm.aarch64.sve.whilelo.c32(i64, i64, i32 immarg)
;;;; @llvm.aarch64.sve.st1.pn.x4.nxv4f32
declare void @llvm.aarch64.sve.st1.pn.x4.nxv4f32(<vscale x 4 x float>, <vscale x 4 x float>, <vscale x 4 x float>, <vscale x 4 x float>, target("aarch64.svcount"), ptr)
;;;; @llvm.aarch64.sve.ld1.pn.x4.nxv4f32
declare {<vscale x 4 x float>, <vscale x 4 x float>, <vscale x 4 x float>, <vscale x 4 x float>} @llvm.aarch64.sve.ld1.pn.x4.nxv4f32(target("aarch64.svcount"), ptr)
;;;; @llvm.aarch64.sme.zero
declare void @llvm.aarch64.sme.zero(i32 immarg)
;;;; @llvm.aarch64.sme.ld1w.horiz
declare void @llvm.aarch64.sme.ld1w.horiz(<vscale x 4 x i1>, ptr, i32 immarg, i32)
;;;; @llvm.aarch64.sme.st1w.horiz
declare void @llvm.aarch64.sme.st1w.horiz(<vscale x 4 x i1>, ptr, i32 immarg, i32)
;;;; @llvm.aarch64.sme.st1w.vert
declare void @llvm.aarch64.sme.st1w.vert(<vscale x 4 x i1>, ptr, i32 immarg, i32)
;;;; @llvm.aarch64.sme.mopa.nxv4f32
declare void @llvm.aarch64.sme.mopa.nxv4f32(i32 immarg, <vscale x 4 x i1>, <vscale x 4 x i1>, <vscale x 4 x float>, <vscale x 4 x float>)
;;;; @llvm.fma.v16f32
declare <16 x float> @llvm.fma.v16f32(<16 x float>, <16 x float>, <16 x float>)
;;;; @llvm.masked.load.v4f32.p0
declare <4 x float> @llvm.masked.load.v4f32.p0(ptr, i32 immarg, <4 x i1>, <4 x float>)
;;;; @llvm.masked.store.v4f32.p0
declare void @llvm.masked.store.v4f32.p0(<4 x float>, ptr, i32 immarg, <4 x i1>)
;;;; @llvm.masked.load.v16f32.p0
declare <16 x float> @llvm.masked.load.v16f32.p0(ptr, i32 immarg, <16 x i1>, <16 x float>)
;;;; @llvm.masked.store.v16f32.p0
declare void @llvm.masked.store.v16f32.p0(<16 x float>, ptr, i32 immarg, <16 x i1>)
;;;; @llvm.cttz.i64
declare i64 @llvm.cttz.i64(i64, i1 immarg)
;;;; @llvm.masked.load.v32i8.p0
declare <32 x i8> @llvm.masked.load.v32i8.p0(ptr, i32 immarg, <32 x i1>, <32 x i8>)
;;;; @llvm.aarch64.isb
declare void @llvm.aarch64.isb(i32)
;;;; @pthread_mutex_init
declare i32 @pthread_mutex_init(ptr, ptr)
;;;; @os_unfair_lock_lock
declare void @os_unfair_lock_lock(ptr)
;;;; @os_unfair_lock_unlock
declare void @os_unfair_lock_unlock(ptr)
;;;; @pthread_mutex_lock
declare i32 @pthread_mutex_lock(ptr)
;;;; @pthread_mutex_unlock
declare i32 @pthread_mutex_unlock(ptr)
;;;; @pthread_cond_init
declare i32 @pthread_cond_init(ptr, ptr)
;;;; @pthread_cond_wait
declare i32 @pthread_cond_wait(ptr, ptr)
;;;; @pthread_cond_signal
declare i32 @pthread_cond_signal(ptr)
;;;; @pthread_create
declare i32 @pthread_create(ptr, ptr, ptr, ptr)
;;;; @pthread_detach
declare i32 @pthread_detach(ptr)
;;;; @sched_yield
declare i32 @sched_yield()
;;;; @memchr
declare ptr @memchr(ptr, i32, i64)
;;;; @open
declare i32 @open(ptr, i32, ...)
;;;; @creat
declare i32 @creat(ptr, i32)
;;;; @fopen
declare ptr @fopen(ptr, ptr)
;;;; @fileno
declare i32 @fileno(ptr)
;;;; @dup
declare i32 @dup(i32)
;;;; @fclose
declare i32 @fclose(ptr)
;;;; @lseek
declare i64 @lseek(i32, i64, i32)
;;;; @read
declare i64 @read(i32, ptr, i64)
;;;; @close
declare i32 @close(i32)
;;;; @access
declare i32 @access(ptr, i32)
;;;; @remove
declare i32 @remove(ptr)
;;;; @mkdir
declare i32 @mkdir(ptr, i32)
;;;; @opendir
declare ptr @opendir(ptr)
;;;; @readdir
declare ptr @readdir(ptr)
;;;; @closedir
declare i32 @closedir(ptr)
;;;; @exit
declare void @exit(i32)
;;;; @getentropy
declare i32 @getentropy(ptr, i64)
;;;; @getenv
declare ptr @getenv(ptr)
;;;; @strlen
declare i64 @strlen(ptr)
;;;; @wyve_append
@wyve_append = private unnamed_addr constant [3 x i8] c"ab\00"
;;;; @__cpu_model
@__cpu_model = external hidden global { i32, i32, i32, [1 x i32] }
;;;; @strtol
declare i64 @strtol(ptr, ptr, i32)
;;;; @sysconf
declare i64 @sysconf(i32)
;;;; @tzset
declare void @tzset()
;;;; @localtime_r
declare ptr @localtime_r(ptr, ptr)
;;;; @clock_gettime
declare i32 @clock_gettime(i32, ptr)
;;;; @sysctlbyname
declare i32 @sysctlbyname(ptr, ptr, ptr, ptr, i64)
;;;; @pthread_cond_broadcast
declare i32 @pthread_cond_broadcast(ptr)
;;;; @llvm.coro.id
declare token @llvm.coro.id(i32, ptr, ptr, ptr)
;;;; @llvm.coro.size.i64
declare i64 @llvm.coro.size.i64()
;;;; @llvm.coro.begin
declare ptr @llvm.coro.begin(token, ptr)
;;;; @llvm.coro.save
declare token @llvm.coro.save(ptr)
;;;; @llvm.coro.suspend
declare i8 @llvm.coro.suspend(token, i1)
;;;; @llvm.coro.free
declare ptr @llvm.coro.free(token, ptr)
;;;; @llvm.coro.end
declare i1 @llvm.coro.end(ptr, i1, token)
;;;; @llvm.coro.resume
declare void @llvm.coro.resume(ptr)
;;;; @llvm.coro.destroy
declare void @llvm.coro.destroy(ptr)
;;;; @llvm.fptoui.sat.i64.f64
declare i64 @llvm.fptoui.sat.i64.f64(double)
;;;; @llvm.uadd.sat.i64
declare i64 @llvm.uadd.sat.i64(i64, i64)
;;;; @realloc
declare ptr @realloc(ptr, i64)
;;;; @nanosleep
declare i32 @nanosleep(ptr, ptr)
;;;; @llvm.aarch64.neon.sqxtn.v4i16
declare <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32>)
;;;; @llvm.aarch64.neon.saddlp.v4i32.v8i16
declare <4 x i32> @llvm.aarch64.neon.saddlp.v4i32.v8i16(<8 x i16>)
;;;; @llvm.vector.reduce.umax.v16i32
declare i32 @llvm.vector.reduce.umax.v16i32(<16 x i32>)
;;;; @llvm.aarch64.neon.uaddlp.v2i64.v4i32
declare <2 x i64> @llvm.aarch64.neon.uaddlp.v2i64.v4i32(<4 x i32>)
;;;; @llvm.fptosi.sat.v2i64.v2f64
declare <2 x i64> @llvm.fptosi.sat.v2i64.v2f64(<2 x double>)
;;;; @llvm.fptosi.sat.v8i32.v8f32
declare <8 x i32> @llvm.fptosi.sat.v8i32.v8f32(<8 x float>)
;;;; @llvm.fptosi.sat.v4i32.v4f32
declare <4 x i32> @llvm.fptosi.sat.v4i32.v4f32(<4 x float>)
;;;; @llvm.vector.reduce.or.v2i64
declare i64 @llvm.vector.reduce.or.v2i64(<2 x i64>)
;;;; @llvm.vector.reduce.or.v8i32
declare i32 @llvm.vector.reduce.or.v8i32(<8 x i32>)
;;;; @llvm.vector.reduce.add.v8i32
declare i32 @llvm.vector.reduce.add.v8i32(<8 x i32>)
;;;; @llvm.vector.reduce.or.v4i32
declare i32 @llvm.vector.reduce.or.v4i32(<4 x i32>)
;;;; @llvm.vector.reduce.add.v4i32
declare i32 @llvm.vector.reduce.add.v4i32(<4 x i32>)
;;;; @llvm.smin.v4i32
declare <4 x i32> @llvm.smin.v4i32(<4 x i32>, <4 x i32>)
;;;; @llvm.smax.v4i32
declare <4 x i32> @llvm.smax.v4i32(<4 x i32>, <4 x i32>)
;;;; @llvm.vector.reduce.add.v4i64
declare i64 @llvm.vector.reduce.add.v4i64(<4 x i64>)
;;;; @llvm.smin.v8i32
declare <8 x i32> @llvm.smin.v8i32(<8 x i32>, <8 x i32>)
;;;; @llvm.smax.v8i32
declare <8 x i32> @llvm.smax.v8i32(<8 x i32>, <8 x i32>)
;;;; @llvm.smax.v16i32
declare <16 x i32> @llvm.smax.v16i32(<16 x i32>, <16 x i32>)
;;;; @llvm.smin.v16i32
declare <16 x i32> @llvm.smin.v16i32(<16 x i32>, <16 x i32>)
;;;; @llvm.vector.reduce.smax.v16i32
declare i32 @llvm.vector.reduce.smax.v16i32(<16 x i32>)
;;;; @llvm.vector.reduce.smin.v16i32
declare i32 @llvm.vector.reduce.smin.v16i32(<16 x i32>)
;;;; @llvm.vector.reduce.or.v16i1
declare i1 @llvm.vector.reduce.or.v16i1(<16 x i1>)
;;;; @llvm.cttz.i16
declare i16 @llvm.cttz.i16(i16, i1 immarg)
;;;; @llvm.umax.v4i32
declare <4 x i32> @llvm.umax.v4i32(<4 x i32>, <4 x i32>)
;;;; @llvm.umax.v8i32
declare <8 x i32> @llvm.umax.v8i32(<8 x i32>, <8 x i32>)
;;;; @llvm.vector.reduce.or.v8i1
declare i1 @llvm.vector.reduce.or.v8i1(<8 x i1>)
;;;; @llvm.cttz.i8
declare i8 @llvm.cttz.i8(i8, i1 immarg)
;;;; @llvm.aarch64.neon.addp.v16i8
declare <16 x i8> @llvm.aarch64.neon.addp.v16i8(<16 x i8>, <16 x i8>)
;;;; @llvm.aarch64.neon.umaxp.v16i8
declare <16 x i8> @llvm.aarch64.neon.umaxp.v16i8(<16 x i8>, <16 x i8>)
;;;; @dprintf
declare i32 @dprintf(i32, ptr, ...)
;;;; @wyve_stop_at
declare hidden void @wyve_stop_at(ptr, i64) nounwind cold noreturn
;;;; @pause
declare i32 @pause() nounwind
;;;; @pipe
declare i32 @pipe(ptr)
;;;; @fcntl
declare i32 @fcntl(i32, i32, ...)
;;;; @poll
declare i32 @poll(ptr, i64, i32)
;;;; @__error
declare ptr @__error()
;;;; @__errno_location
declare ptr @__errno_location()
;;;; @kill
declare i32 @kill(i32, i32)
;;;; @waitid
declare i32 @waitid(i32, i32, ptr, i32)
;;;; @waitpid
declare i32 @waitpid(i32, ptr, i32)
;;;; @pipe2
declare i32 @pipe2(ptr, i32)
;;;; @posix_spawn
declare i32 @posix_spawn(ptr, ptr, ptr, ptr, ptr, ptr)
;;;; @posix_spawn_file_actions_init
declare i32 @posix_spawn_file_actions_init(ptr)
;;;; @posix_spawn_file_actions_addopen
declare i32 @posix_spawn_file_actions_addopen(ptr, i32, ptr, i32, i16)
;;;; @posix_spawn_file_actions_adddup2
declare i32 @posix_spawn_file_actions_adddup2(ptr, i32, i32)
;;;; @posix_spawn_file_actions_destroy
declare i32 @posix_spawn_file_actions_destroy(ptr)
;;;; @posix_spawnattr_init
declare i32 @posix_spawnattr_init(ptr)
;;;; @posix_spawnattr_setflags
declare i32 @posix_spawnattr_setflags(ptr, i16)
;;;; @posix_spawnattr_destroy
declare i32 @posix_spawnattr_destroy(ptr)
;;;; @_NSGetEnviron
declare ptr @_NSGetEnviron()
;;;; @environ
@environ = external global ptr
