// The same three programs in safe Rust, as one would write them: the list owns with `Box`; the tree and the cache,
// whose objects are seen from two sides, keep all objects in a `Vec` and refer to them by index.
use std::{hint::black_box, time::Instant};
const NIL: u32 = u32::MAX;

struct Luck(u64);
impl Luck { fn next(&mut self) -> u64 { self.0 ^= self.0 << 13; self.0 ^= self.0 >> 7; self.0 ^= self.0 << 17; self.0 } }

fn measure(name: &str, steps: u64, mut work: impl FnMut() -> u64) {
    let (start, mut least, mut sum, laps) = (Instant::now(), f64::MAX, 0u64, 200000 / steps + 1);
    let mut rounds = 0;
    while rounds < 5 || start.elapsed().as_millis() < 150 {
        let mut s = 0u64; let t = Instant::now();
        for _ in 0..laps { s = s.wrapping_mul(31).wrapping_add(work()); }
        least = least.min(t.elapsed().as_nanos() as f64);
        if rounds < 5 { sum = sum.wrapping_mul(31).wrapping_add(s); }
        rounds += 1;
    }
    println!("{} {:.4} {}", name, least / (steps * laps) as f64, sum);
}

mod list {
    use super::*;
    pub struct Object { value: u64, _key: u64, next: Option<Box<Object>> }
    pub fn build(n: u64, luck: &mut Luck) -> Option<Box<Object>> {
        let mut all: Vec<_> = (0..n).map(|i| Box::new(Object { value: i * 7, _key: i, next: None })).collect();
        for i in (1..n as usize).rev() { let j = (luck.next() % (i as u64 + 1)) as usize; all.swap(i, j); }
        let mut head = None;
        while let Some(mut o) = all.pop() { o.next = head; head = Some(o); }
        head
    }
    #[inline(never)] pub fn walk(head: &Option<Box<Object>>) -> u64 {
        let (mut sum, mut at) = (0u64, head.as_deref());
        while let Some(o) = at { sum = sum.wrapping_add(o.value); at = o.next.as_deref(); }
        sum
    }
    #[inline(never)] pub fn churn(head: &mut Option<Box<Object>>) -> u64 {
        let (mut sum, mut i, mut at) = (0u64, 0u64, head.as_deref_mut());
        while let Some(o) = at {
            sum = sum.wrapping_add(o.value); i += 1;
            if i % 8 == 0 {
                let Some(old) = o.next.take() else { break };
                let Object { value, next, .. } = *old;
                o.next = Some(Box::new(Object { value: value + 1, _key: i, next }));
            }
            at = o.next.as_deref_mut();
        }
        sum
    }
    pub fn drop_all(mut head: Option<Box<Object>>) { while let Some(mut o) = head { head = o.next.take(); } }
}

mod tree {
    use super::*;
    struct Object { key: u64, value: u64, left: u32, right: u32, parent: u32 }
    pub struct Tree { all: Vec<Object>, gone: Vec<u32>, root: u32 }
    impl Tree {
        pub fn new() -> Tree { Tree { all: vec![], gone: vec![], root: NIL } }
        pub fn insert(&mut self, key: u64) {
            let (mut parent, mut o, mut right) = (NIL, self.root, false);
            while o != NIL {
                let x = &mut self.all[o as usize];
                parent = o; right = key > x.key;
                if key == x.key { x.value += 1; return; }
                o = if right { x.right } else { x.left };
            }
            let new = Object { key, value: 1, left: NIL, right: NIL, parent };
            let at = if let Some(i) = self.gone.pop() { self.all[i as usize] = new; i } else { self.all.push(new); self.all.len() as u32 - 1 };
            if parent == NIL { self.root = at } else if right { self.all[parent as usize].right = at } else { self.all[parent as usize].left = at }
        }
        fn first(&self, mut o: u32) -> u32 { loop { let l = self.all[o as usize].left; if l == NIL { return o } o = l; } }
        fn after(&self, mut o: u32) -> u32 {
            let x = &self.all[o as usize];
            if x.right != NIL { return self.first(x.right); }
            let mut up = x.parent;
            while up != NIL && self.all[up as usize].right == o { o = up; up = self.all[up as usize].parent; }
            up
        }
        fn find(&self, key: u64) -> u32 {
            let mut o = self.root;
            while o != NIL { let x = &self.all[o as usize]; if x.key == key { break } o = if key > x.key { x.right } else { x.left }; }
            o
        }
        fn replace(&mut self, a: u32, b: u32) {
            let up = self.all[a as usize].parent;
            if up == NIL { self.root = b } else { let u = &mut self.all[up as usize]; if u.left == a { u.left = b } else { u.right = b } }
            if b != NIL { self.all[b as usize].parent = up; }
        }
        fn erase(&mut self, o: u32) {
            let (left, right) = { let x = &self.all[o as usize]; (x.left, x.right) };
            if left == NIL { self.replace(o, right) } else if right == NIL { self.replace(o, left) } else {
                let next = self.first(right);
                if next != right {
                    let r = self.all[next as usize].right;
                    self.replace(next, r);
                    self.all[next as usize].right = right; self.all[right as usize].parent = next;
                }
                self.replace(o, next);
                self.all[next as usize].left = left; self.all[left as usize].parent = next;
            }
            self.gone.push(o);
        }
        #[inline(never)] pub fn look(&self, keys: &[u64]) -> u64 { keys.iter().fold(0u64, |s, &k| s.wrapping_add(self.all[self.find(k) as usize].value)) }
        #[inline(never)] pub fn walk(&self) -> u64 {
            let (mut sum, mut o) = (0u64, self.first(self.root));
            while o != NIL { sum = sum.wrapping_mul(3).wrapping_add(self.all[o as usize].key); o = self.after(o); }
            sum
        }
        #[inline(never)] pub fn churn(&mut self, keys: &mut [u64]) -> u64 {
            for k in keys.iter_mut().step_by(4) { let o = self.find(*k); self.erase(o); *k += 2; self.insert(*k); }
            self.all[self.root as usize].key
        }
    }
}

mod lru {
    use super::*;
    struct Object { key: u64, value: u64, next: u32, before: u32, chain: u32 }
    pub struct Cache { all: Vec<Object>, table: Vec<u32>, newest: u32, oldest: u32, capacity: usize, mask: u64 }
    impl Cache {
        pub fn new(capacity: usize) -> Cache { let size = capacity.next_power_of_two(); Cache { all: vec![], table: vec![NIL; size], newest: NIL, oldest: NIL, capacity, mask: size as u64 - 1 } }
        fn place(&self, key: u64) -> usize { (key.wrapping_mul(0x9E3779B97F4A7C15) >> 32 & self.mask) as usize }
        fn unlink(&mut self, o: u32) {
            let (before, next) = { let x = &self.all[o as usize]; (x.before, x.next) };
            if before != NIL { self.all[before as usize].next = next } else { self.newest = next }
            if next != NIL { self.all[next as usize].before = before } else { self.oldest = before }
        }
        fn push(&mut self, o: u32) {
            let next = self.newest;
            { let x = &mut self.all[o as usize]; x.next = next; x.before = NIL; }
            if next != NIL { self.all[next as usize].before = o } else { self.oldest = o }
            self.newest = o;
        }
        fn get(&mut self, key: u64) -> u64 {
            let slot = self.place(key);
            let mut o = self.table[slot];
            while o != NIL { let x = &self.all[o as usize]; if x.key == key { break } o = x.chain; }
            if o != NIL { if o != self.newest { self.unlink(o); self.push(o); } return self.all[o as usize].value; }
            let at;
            if self.all.len() == self.capacity {
                at = self.oldest;
                self.unlink(at);
                let (old, chain) = { let x = &self.all[at as usize]; (x.key, x.chain) };
                let slot = self.place(old);
                if self.table[slot] == at { self.table[slot] = chain } else {
                    let mut p = self.table[slot];
                    while self.all[p as usize].chain != at { p = self.all[p as usize].chain; }
                    self.all[p as usize].chain = chain;
                }
                self.all[at as usize] = Object { key, value: key * 3, next: NIL, before: NIL, chain: self.table[slot_of(key, self.mask)] };
            } else { at = self.all.len() as u32; self.all.push(Object { key, value: key * 3, next: NIL, before: NIL, chain: self.table[slot] }); }
            self.table[slot] = at;
            self.push(at);
            1
        }
        #[inline(never)] pub fn serve(&mut self, asked: &[u64]) -> u64 { let mut s = 0u64; for &k in asked { s = s.wrapping_add(self.get(k)); } s }
    }
    fn slot_of(key: u64, mask: u64) -> usize { (key.wrapping_mul(0x9E3779B97F4A7C15) >> 32 & mask) as usize }
}

fn main() {
    let words: Vec<String> = std::env::args().collect();
    let n: u64 = words[2].parse().unwrap();
    let mut luck = Luck(88172645463325252);
    match words[1].as_str() {
        "list" => {
            let mut head = list::build(n, &mut luck);
            measure("list-walk", n, || list::walk(black_box(&head)));
            measure("list-churn", n, || list::churn(&mut head));
            list::drop_all(head);
        }
        "tree" => {
            let mut keys: Vec<u64> = (0..n).map(|i| i << 32).collect();
            for i in (1..n as usize).rev() { let j = (luck.next() % (i as u64 + 1)) as usize; keys.swap(i, j); }
            let mut t = tree::Tree::new();
            for &k in &keys { t.insert(k); }
            measure("tree-find", n, || black_box(&t).look(black_box(&keys)));
            measure("tree-walk", n, || black_box(&t).walk());
            measure("tree-churn", n / 4, || t.churn(&mut keys));
        }
        _ => {
            let many = if n > 25000 { n * 4 } else { 100000 };
            let asked: Vec<u64> = (0..many).map(|_| if luck.next() % 10 < 8 { luck.next() % (n / 2) } else { luck.next() % (n * 2) }).collect();
            let mut c = lru::Cache::new(n as usize);
            measure("lru-get", many, || c.serve(&asked));
        }
    }
}
