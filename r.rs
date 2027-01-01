#![crate_type = "staticlib"]
// as one would write it, with a slice for the result; and with the iterator of the library into a Vec
#[no_mangle] pub unsafe extern "C" fn r_over(xs: *const i32, out: *mut i32, n: usize, t: i32) -> usize {
    let xs = std::slice::from_raw_parts(xs, n); let out = std::slice::from_raw_parts_mut(out, n); let mut k = 0;
    for &x in xs { if x < t { out[k] = x; k += 1; } } k }
#[no_mangle] pub unsafe extern "C" fn r_fresh(xs: *const i32, out: *mut i32, n: usize, _t: i32) -> usize {
    let xs = std::slice::from_raw_parts(xs, n); let out = std::slice::from_raw_parts_mut(out, n); let mut k = 0;
    for w in xs.windows(2) { if w[1] != w[0] { out[k] = w[1]; k += 1; } } k }
