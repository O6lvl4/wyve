unsafe fn of<'a, T>(p: *const T, n: usize) -> &'a [T] { std::slice::from_raw_parts(p, n) }
#[no_mangle] pub unsafe extern "C" fn r_sum(s: *const u8, n: usize) -> i64 {
    let (mut sum, mut value) = (0i64, 0i64);
    for &c in of(s, n) { if c == b',' { sum += value; value = 0; } else { value = value * 10 + c as i64 - 48; } }
    sum + value
}
