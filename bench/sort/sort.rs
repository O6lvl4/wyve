// The same orders with the standard library of Rust.
use std::cmp::Ordering;
#[repr(C)] #[derive(Clone, Copy)] pub struct Ball { x: f32, speed: f32, hits: i32 }
fn order(a: &Ball, b: &Ball) -> Ordering { if a.speed != b.speed { if a.speed < b.speed { Ordering::Less } else { Ordering::Greater } } else { a.hits.cmp(&b.hits) } }
#[no_mangle] pub unsafe extern "C" fn r_stable(p: *mut Ball, n: usize) { std::slice::from_raw_parts_mut(p, n).sort_by(order) }
#[no_mangle] pub unsafe extern "C" fn r_unstable(p: *mut Ball, n: usize) { std::slice::from_raw_parts_mut(p, n).sort_unstable_by(order) }
#[no_mangle] pub unsafe extern "C" fn r_ints(p: *mut i32, n: usize) { std::slice::from_raw_parts_mut(p, n).sort_unstable() }
#[no_mangle] pub unsafe extern "C" fn r_doubles(p: *mut f64, n: usize) { std::slice::from_raw_parts_mut(p, n).sort_unstable_by(|a, b| a.partial_cmp(b).unwrap_or(Ordering::Equal)) }
