// The programs in safe Rust, but for the slices made of what C passes.
use std::slice::{from_raw_parts as of, from_raw_parts_mut as of_mut};
#[repr(C)]
pub struct Ball { x: f32, speed: f32, hits: i32 }

#[no_mangle] pub unsafe extern "C" fn r_scale(a: f32, x: *const f32, y: *mut f32, n: usize) {
    for (y, x) in of_mut(y, n).iter_mut().zip(of(x, n)) { *y = a * x + *y; }
}
#[no_mangle] pub unsafe extern "C" fn r_move(b: *mut Ball, n: usize, dt: f32) { for b in of_mut(b, n) { b.x += b.speed * dt; } }
#[no_mangle] pub unsafe extern "C" fn r_total(x: *const i32, n: usize) -> i64 { of(x, n).iter().map(|&x| x as i64).sum() }
fn quick(xs: &mut [i32]) {
    if xs.len() < 2 { return; }
    let last = xs.len() - 1;
    let mid = last / 2;
    let pivot = xs[mid];
    xs[mid] = xs[last];
    let mut at = 0;
    for i in 0..last { let v = xs[i]; if v < pivot { xs[i] = xs[at]; xs[at] = v; at += 1; } }
    xs[last] = xs[at];
    xs[at] = pivot;
    let (left, right) = xs.split_at_mut(at);
    quick(left);
    quick(&mut right[1..]);
}
#[no_mangle] pub unsafe extern "C" fn r_sort(x: *mut i32, n: usize) { quick(of_mut(x, n)) }
#[no_mangle] pub extern "C" fn r_primes(n: usize) -> u64 {
    let mut composite = vec![false; n];
    let mut count = 0;
    for i in 2..n {
        if !composite[i] { count += 1; let mut j = i * i; while j < n { composite[j] = true; j += i; } }
    }
    count
}
#[no_mangle] pub unsafe extern "C" fn r_sum(s: *const u8, n: usize) -> i64 {
    let (mut sum, mut value) = (0i64, 0i64);
    for &c in of(s, n) { if c == b',' { sum += value; value = 0; } else { value = value * 10 + c as i64 - 48; } }
    sum + value
}
#[no_mangle] pub unsafe extern "C" fn r_largest(s: *const u8, n: usize) -> i32 {
    let (mut most, mut value) = (0i32, 0i32);
    for &c in of(s, n) { if c == b',' { most = most.max(value); value = 0; } else { value = value * 10 + c as i32 - 48; } }
    most.max(value)
}
#[no_mangle] pub unsafe extern "C" fn r_find(part: *const u8, m: usize, text: *const u8, n: usize) -> u64 {
    let (part, text) = (std::str::from_utf8_unchecked(of(part, m)), std::str::from_utf8_unchecked(of(text, n)));
    text.find(part).unwrap_or(n) as u64
}
#[no_mangle] pub unsafe extern "C" fn r_hash(s: *const u8, n: usize) -> u64 {
    of(s, n).iter().fold(2166136261, |h, &c| ((h ^ c as u64).wrapping_mul(16777619)) & 0xffffffff)
}
#[no_mangle] pub extern "C" fn r_fib(n: i32) -> i64 { if n < 2 { n as i64 } else { r_fib(n - 1) + r_fib(n - 2) } }
#[no_mangle] pub extern "C" fn r_collatz(n: u64) -> u64 {
    let mut best = 0;
    for i in 1..n {
        let (mut steps, mut x) = (0, i);
        while x != 1 { x = if x % 2 == 0 { x / 2 } else { 3 * x + 1 }; steps += 1; }
        if steps > best { best = steps; }
    }
    best
}
#[no_mangle] pub unsafe extern "C" fn r_multiply(a: *const f32, b: *const f32, c: *mut f32, n: usize) {
    let (a, b, c) = (of(a, n * n), of(b, n * n), of_mut(c, n * n));
    for (row, out) in a.chunks(n).zip(c.chunks_mut(n)) {
        for (&f, line) in row.iter().zip(b.chunks(n)) { for (o, &v) in out.iter_mut().zip(line) { *o += f * v; } }
    }
}
unsafe fn pairs<'a>(a: *const u8, b: *const u8, starts: *const u64, lengths: *const u64, n: usize) -> impl Iterator<Item = (&'a [u8], &'a [u8])> {
    let (a, b) = (of(a, 8192), of(b, 8192));
    of(starts, n).iter().zip(of(lengths, n)).map(move |(&s, &l)| (&a[s as usize..][..l as usize], &b[s as usize..][..l as usize]))
}
#[no_mangle] pub unsafe extern "C" fn r_equal(a: *const u8, b: *const u8, starts: *const u64, lengths: *const u64, n: usize) -> u64 {
    pairs(a, b, starts, lengths, n).map(|(x, y)| (x == y) as u64).sum()
}
#[no_mangle] pub unsafe extern "C" fn r_order(a: *const u8, b: *const u8, starts: *const u64, lengths: *const u64, n: usize) -> i64 {
    pairs(a, b, starts, lengths, n).map(|(x, y)| x.cmp(y) as i64).sum()
}
// numbers.wyv: the standard library, which asks the system
macro_rules! one { ($all:ident, $chain:ident, $t:ty, $small:expr, $f:expr) => {
    #[no_mangle] pub unsafe extern "C" fn $all(x: *const $t, y: *const $t, out: *mut $t, n: usize) {
        let (x, y, out) = (std::slice::from_raw_parts(x, n), std::slice::from_raw_parts(y, n), std::slice::from_raw_parts_mut(out, n));
        for ((o, a), b) in out.iter_mut().zip(x).zip(y) { *o = $f(*a, *b); }
    }
    #[no_mangle] pub unsafe extern "C" fn $chain(x: *const $t, y: *const $t, n: usize) -> $t {
        let mut last: $t = 0.0;
        for (a, b) in std::slice::from_raw_parts(x, n).iter().zip(std::slice::from_raw_parts(y, n)) { last = $f(*a + last * $small, *b); }
        last
    }
} }
one!(r_sin, r_sin_chain, f64, 1e-30, |a: f64, _b: f64| a.sin());
one!(r_cos, r_cos_chain, f64, 1e-30, |a: f64, _b: f64| a.cos());
one!(r_tan, r_tan_chain, f64, 1e-30, |a: f64, _b: f64| a.tan());
one!(r_exp, r_exp_chain, f64, 1e-30, |a: f64, _b: f64| a.exp());
one!(r_log, r_log_chain, f64, 1e-30, |a: f64, _b: f64| a.ln());
one!(r_atan, r_atan_chain, f64, 1e-30, |a: f64, _b: f64| a.atan());
one!(r_tanh, r_tanh_chain, f64, 1e-30, |a: f64, _b: f64| a.tanh());
one!(r_pow, r_pow_chain, f64, 1e-30, |a: f64, b: f64| a.powf(b));
one!(r_atan2, r_atan2_chain, f64, 1e-30, |a: f64, b: f64| a.atan2(b));
one!(r_sinf, r_sinf_chain, f32, 1e-30, |a: f32, _b: f32| a.sin());
one!(r_expf, r_expf_chain, f32, 1e-30, |a: f32, _b: f32| a.exp());
one!(r_powf, r_powf_chain, f32, 1e-30, |a: f32, b: f32| a.powf(b));
one!(r_asin, r_asin_chain, f64, 1e-30, |a: f64, _b: f64| a.asin());
one!(r_acos, r_acos_chain, f64, 1e-30, |a: f64, _b: f64| a.acos());
one!(r_sinh, r_sinh_chain, f64, 1e-30, |a: f64, _b: f64| a.sinh());
one!(r_cosh, r_cosh_chain, f64, 1e-30, |a: f64, _b: f64| a.cosh());
one!(r_log2, r_log2_chain, f64, 1e-30, |a: f64, _b: f64| a.log2());
one!(r_log10, r_log10_chain, f64, 1e-30, |a: f64, _b: f64| a.log10());
one!(r_exp2, r_exp2_chain, f64, 1e-30, |a: f64, _b: f64| a.exp2());
one!(r_cbrt, r_cbrt_chain, f64, 1e-30, |a: f64, _b: f64| a.cbrt());
one!(r_hypot, r_hypot_chain, f64, 1e-30, |a: f64, b: f64| a.hypot(b));
one!(r_fmod, r_fmod_chain, f64, 1e-30, |a: f64, b: f64| a % b);
