// The same orders with the standard library of Rust.
use std::cmp::Ordering;
#[repr(C)] #[derive(Clone, Copy)] pub struct Ball { x: f32, speed: f32, hits: i32 }
fn order(a: &Ball, b: &Ball) -> Ordering { if a.speed != b.speed { if a.speed < b.speed { Ordering::Less } else { Ordering::Greater } } else { a.hits.cmp(&b.hits) } }
#[no_mangle] pub unsafe extern "C" fn r_stable(p: *mut Ball, n: usize) { std::slice::from_raw_parts_mut(p, n).sort_by(order) }
#[no_mangle] pub unsafe extern "C" fn r_unstable(p: *mut Ball, n: usize) { std::slice::from_raw_parts_mut(p, n).sort_unstable_by(order) }
#[no_mangle] pub unsafe extern "C" fn r_ints(p: *mut i32, n: usize) { std::slice::from_raw_parts_mut(p, n).sort_unstable() }
#[no_mangle] pub unsafe extern "C" fn r_doubles(p: *mut f64, n: usize) { std::slice::from_raw_parts_mut(p, n).sort_unstable_by(|a, b| a.partial_cmp(b).unwrap_or(Ordering::Equal)) }
#[repr(C)] #[derive(Clone, Copy)] pub struct Row { a: f64, id: i64, c: f32, d: f32, e: f32, f: f32, k: i32, g: i32 }
#[no_mangle] pub unsafe extern "C" fn r_rows(p: *mut Row, n: usize) { std::slice::from_raw_parts_mut(p, n).sort_by(|a, b| a.k.cmp(&b.k)) }
#[no_mangle] pub unsafe extern "C" fn r_rows_u(p: *mut Row, n: usize) { std::slice::from_raw_parts_mut(p, n).sort_unstable_by(|a, b| a.k.cmp(&b.k)) }
#[no_mangle] pub unsafe extern "C" fn r_digits(p: *mut i32, n: usize) { std::slice::from_raw_parts_mut(p, n).sort_by(|a, b| (a % 10).cmp(&(b % 10))) }
#[no_mangle] pub unsafe extern "C" fn r_digits_u(p: *mut i32, n: usize) { std::slice::from_raw_parts_mut(p, n).sort_unstable_by(|a, b| (a % 10).cmp(&(b % 10))) }
