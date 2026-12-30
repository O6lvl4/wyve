use std::collections::HashMap; use std::slice::from_raw_parts as s;
#[no_mangle] pub unsafe extern "C" fn r_make(k:*const i32,n:usize)->*mut HashMap<i32,i64>{let k=s(k,n);let mut d=HashMap::new();for i in 0..n{d.insert(k[i],i as i64+1);}Box::into_raw(Box::new(d))}
#[no_mangle] pub unsafe extern "C" fn r_find(d:*const HashMap<i32,i64>,a:*const i32,n:usize)->i64{let mut t=0i64;for x in s(a,n){t+=*(*d).get(x).unwrap_or(&0);}t}
#[no_mangle] pub unsafe extern "C" fn r_free(d:*mut HashMap<i32,i64>){drop(Box::from_raw(d))}
