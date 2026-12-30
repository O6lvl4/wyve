//! The crate says what `wyvec` says. `WYVEC` names the one to compare with; without it those tests say so and do nothing.

use std::{fs, path::PathBuf, process::Command};
use wyve::{compile, compile_files, compile_path, Target};

fn programs() -> Vec<PathBuf> {
    let root = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("..");
    let mut all: Vec<PathBuf> = ["tests", "examples", "examples/invalid"]
        .iter()
        .flat_map(|d| fs::read_dir(root.join(d)).unwrap())
        .map(|f| f.unwrap().path())
        .filter(|p| p.extension().is_some_and(|e| e == "wyv"))
        .collect();
    all.sort();
    assert!(all.len() > 150, "{}", all.len());
    all
}

/// All programs of the repository, right and wrong ones: the same IR to the byte, or the same words on what is wrong.
#[test]
fn as_wyvec() {
    let Some(wyvec) = std::env::var_os("WYVEC") else { return eprintln!("WYVEC is not set: nothing was compared") };
    let (mut made, mut refused) = (0, 0);
    for p in programs() {
        let args = [
            "build".as_ref(),
            p.as_os_str(),
            "--target".as_ref(),
            "wasm32-wasip1".as_ref(),
            "-o".as_ref(),
            "/dev/stdout".as_ref(),
        ];
        let theirs = Command::new(&wyvec).args(args).output().unwrap();
        match compile_path(&p, Target::Wasm32Wasip1) {
            Ok(m) => {
                assert!(theirs.status.success() && m.ir.as_bytes() == theirs.stdout, "{}: another IR", p.display());
                made += 1;
            }
            Err(e) => {
                assert!(!theirs.status.success(), "{}: {e}", p.display());
                assert_eq!(
                    e.to_string().trim_end(),
                    String::from_utf8_lossy(&theirs.stderr).trim_end(),
                    "{}",
                    p.display()
                );
                refused += 1;
            }
        }
    }
    eprintln!("{made} with the same IR, {refused} refused with the same words");
    assert!(made > 120 && refused > 10, "{made} {refused}");
}

#[test]
fn a_mistake_has_a_place() {
    let e = compile("int main(void)\n{\n    int a = 1.5;\n    return 0;\n}\n", Target::Wasm32Wasip1).unwrap_err();
    let m = &e.mistakes[0];
    assert_eq!((m.file.as_str(), m.line, m.unsupported), ("main.wyv", Some(3), false), "{m:?}");
    assert!(!m.message.is_empty() && !m.message.contains('$'), "{m:?}");
    assert!(e.to_string().starts_with(&format!("error: {}\n  --> main.wyv:3", m.message)), "{e}");
}

#[test]
fn texts_import_each_other() {
    let main = "#import \"lib/twice.wyv\"\nint main(void) { Log(@\"%d\", [Twice of:21]); return 0; }\n";
    let twice =
        "@interface Twice\n+ (int)of:(int)n;\n@end\n@implementation Twice\n+ (int)of:(int)n { return n * 2; }\n@end\n";
    assert!(compile_files(&[("main.wyv", main), ("lib/twice.wyv", twice)], Target::Wasm32Wasip1)
        .unwrap()
        .ir
        .contains("@Twice_of_"));
    // what is not given is not looked for on the disk, and a mistake in another text is said to be there
    let e = compile_files(&[("main.wyv", main)], Target::Wasm32Wasip1).unwrap_err();
    assert!(e.mistakes[0].message.contains("there is no file `lib/twice.wyv`"), "{e}");
    let e = compile_files(&[("main.wyv", main), ("lib/twice.wyv", &twice.replace("n * 2", "m"))], Target::Wasm32Wasip1)
        .unwrap_err();
    assert_eq!((e.mistakes[0].file.as_str(), e.mistakes[0].line), ("lib/twice.wyv", Some(5)), "{e}");
    assert!(compile_files(&[], Target::Wasm32Wasip1).is_err());
}

#[test]
fn libraries_of_c() {
    let text = "@interface M : CLibrary\n@link(\"m\")\n@symbol(\"cbrt\")\n+ (double)root:(double)x;\n@end\nint main(void) { Log(@\"%.1f\", [M root:27.0]); return 0; }\n";
    assert_eq!(compile(text, Target::Aarch64AppleDarwin).unwrap().links, ["m"]);
}

/// The IR is for any processor of the kind, and not for the one that compiles it.
#[test]
fn what_every_processor_has() {
    let text = "@interface T\n+ (int)f;\n@end\n@implementation T\n+ (int)f { if (@available(NAME, tested)) { return 41; } else { return 42; } }\n@end\nint main(void) { return [T f]; }\n";
    let gives = |name: &str, n: &str, t| {
        compile(&text.replace("NAME", name), t).unwrap_or_else(|e| panic!("{e}")).ir.contains(n)
    };
    assert!(gives("arm64", "41", Target::Aarch64Linux) && !gives("arm64", "41", Target::Wasm32Wasip1));
    assert!(gives("sme", "42", Target::Aarch64AppleDarwin));
}

/// From Wyve to a program that runs, in one process.
#[test]
fn with_llvm_irlink() {
    use llvm_irlink::{Build, Target as To, Toolchain};
    let text = fs::read_to_string(PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../tests/nodes.wyv")).unwrap();
    let tools = Toolchain::find().unwrap();
    let out = |name: &str| PathBuf::from(env!("CARGO_TARGET_TMPDIR")).join(name);
    let make = |target, to: &str, name: &str| {
        let to = To::parse(to).unwrap();
        Build::new(to).ir(compile(&text, target).unwrap().ir).link(&tools, out(name)).unwrap();
    };
    make(Target::Wasm32Wasip1, "wasm32-wasip1", "nodes.wasm");
    let run = r#"const { WASI } = require("wasi"), w = new WASI({ version: "preview1", args: ["p"] });
        WebAssembly.instantiate(require("fs").readFileSync(process.argv[1]), w.getImportObject()).then(m => process.exit(w.start(m.instance)));"#;
    let wasm = Command::new("node").args(["--no-warnings", "-e", run]).arg(out("nodes.wasm")).output().unwrap();
    assert!(wasm.status.success() && wasm.stdout.starts_with(b"8 nodes, 4 deep, 60 is there\n"), "{wasm:?}");
    make(Target::Aarch64Linux, "aarch64-unknown-linux-musl", "nodes-linux");
    if cfg!(all(target_os = "macos", target_arch = "aarch64")) {
        make(Target::Aarch64AppleDarwin, "aarch64-apple-darwin", "nodes-mac");
        assert_eq!(Command::new(out("nodes-mac")).output().unwrap().stdout, wasm.stdout);
    }
}
