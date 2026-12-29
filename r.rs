#[repr(C)] pub struct Ball { x: f32, speed: f32, hits: i32 }
#[no_mangle] pub unsafe extern "C" fn r_move(b: *mut Ball, n: usize, dt: f32) { for b in unsafe { std::slice::from_raw_parts_mut(b, n) } { b.x += b.speed * dt; } }
