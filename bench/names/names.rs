struct P { name: String, score: i32 }
fn read(t: &[u8]) -> Vec<P> { let s = unsafe { std::str::from_utf8_unchecked(t) }; let mut v = Vec::new(); let mut start = 0; for i in 0..t.len() { if t[i] == b';' { v.push(P { name: s[start..i].to_string(), score: (i - start) as i32 }); start = i + 1; } } v }
fn check(v: &[P]) -> i64 { let mut s = 0i64; for p in v { s = (s * 31 + p.score as i64 + p.name.as_bytes()[0] as i64) % 1000003; } s }
#[no_mangle] pub unsafe extern "C" fn r_build(t: *const u8, n: usize) -> i64 { check(&read(std::slice::from_raw_parts(t, n))) }
#[no_mangle] pub unsafe extern "C" fn r_sort(t: *const u8, n: usize) -> i64 { let mut v = read(std::slice::from_raw_parts(t, n)); v.sort_by(|a, b| a.name.cmp(&b.name)); check(&v) }
