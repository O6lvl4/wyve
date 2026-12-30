//! The compiler is written in Rattle, in `../rattle/wyve`, and there is no other source of it. Rattle is Rust with proofs: without
//! what is there for these, `rustc` reads it. This leaves them out, and puts what remains where `src/lib.rs` takes it from.

use std::{env, fs, path::Path};

/// What stands before a proof in braces, at the start of a line
const PROOFS: [&str; 7] = ["ghost", "ensures", "requires", "invariant", "decreases", "total_if", "panics_only_if"];

fn main() {
    let from = Path::new(&env::var("CARGO_MANIFEST_DIR").unwrap()).join("../rattle/wyve/src");
    let to = Path::new(&env::var("OUT_DIR").unwrap()).join("wyve");
    println!("cargo::rerun-if-changed={}", from.display());
    println!("cargo::rerun-if-changed=build.rs");
    if to.exists() {
        fs::remove_dir_all(&to).unwrap();
    }
    copy(&from, &to);
    // the root of the compiler is a module here, and each of its modules says where it is
    let root = fs::read_to_string(from.join("lib.rt")).unwrap();
    let modules: Vec<&str> = root.lines().filter_map(|l| l.strip_prefix("pub mod ")?.strip_suffix(';')).collect();
    assert!(modules.len() > 50, "lib.rt lists its modules in another way");
    let text: String =
        modules.iter().map(|m| format!("#[path = {:?}]\npub mod {m};\n", to.join(format!("{m}.rs")))).collect();
    fs::write(to.with_file_name("modules.rs"), text).unwrap();
}

fn copy(from: &Path, to: &Path) {
    fs::create_dir_all(to).unwrap();
    for f in fs::read_dir(from).unwrap_or_else(|e| panic!("{}: {e}", from.display())) {
        let f = f.unwrap().path();
        let there = to.join(f.file_name().unwrap());
        if f.is_dir() {
            copy(&f, &there);
        } else if f.extension().is_some_and(|e| e == "rt") {
            fs::write(there.with_extension("rs"), in_rust(&fs::read_to_string(&f).unwrap())).unwrap();
        } else {
            fs::copy(&f, &there).unwrap();
        }
    }
}

fn in_rust(text: &str) -> String {
    let mut out = String::new();
    // how many braces of a proof are open
    let mut open = 0;
    for line in text.lines() {
        let words = line.trim_start();
        if open == 0 {
            let is_proof =
                PROOFS.iter().any(|p| words.strip_prefix(p).is_some_and(|r| r.starts_with(' ') && r.contains('{')));
            if !is_proof {
                if words != "#![dialect(Rust)]" {
                    // an example in a comment is Wyve or IR, and cargo would try it as Rust
                    let comment = ["//!", "///"].iter().find_map(|c| words.strip_prefix(c));
                    let line = comment.map_or(line.into(), |c| format!("//{c}")).replace("crate::", "crate::inside::");
                    out.push_str(&line.replace("std::thread::join_with_stack(", "crate::join_with_stack("));
                }
                // also where nothing is left, so that the lines are those of the source
                out.push('\n');
                continue;
            }
        }
        open += line.matches('{').count();
        open -= line.matches('}').count();
        assert!(open > 0 || line.trim_end().ends_with(['}', ';', ',']), "a proof and more in one line: {line}");
        out.push('\n');
    }
    assert_eq!(open, 0, "a proof does not end");
    out
}
