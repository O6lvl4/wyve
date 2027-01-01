//! The [Wyve](https://github.com/wyve-lang/wyve) compiler as a library: from Wyve to LLVM IR.
//!
//! ```
//! let ir = wyve::compile("int main(void) { Log(@\"hello\"); return 0; }", wyve::Target::Wasm32Wasip1)?.ir;
//! assert!(ir.starts_with("target triple = \"wasm32-unknown-wasip1\""));
//! # Ok::<(), wyve::Error>(())
//! ```
//!
//! [`llvm-irlink`](https://github.com/wyve-lang/llvm-irlink) makes a program of the IR.

use inside::{
    emit::{self, Machine, Part, Scatter},
    lex::Mistake,
    load::{Files, Stop},
    opt::{best, Asking},
    program::Program,
    typed::Prog,
    walk::lookup,
    wasi,
};
use std::{collections::BTreeSet, fmt};

/// The compiler, as `build.rs` leaves it. It changes from day to day, so nothing of it is to be seen from outside.
#[allow(dead_code, unused, clippy::all)]
#[rustfmt::skip]
mod inside {
    include!(concat!(env!("OUT_DIR"), "/modules.rs"));
}

/// What the program is for.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
#[non_exhaustive]
pub enum Target {
    /// WebAssembly with WASI, `wasm32-wasip1`
    Wasm32Wasip1,
    /// A Mac with a processor of Apple's, `aarch64-apple-darwin`
    Aarch64AppleDarwin,
    /// Linux on Arm, `aarch64-unknown-linux-musl` or `-gnu`
    Aarch64Linux,
}

/// What was made of a program.
#[derive(Clone, Debug)]
#[non_exhaustive]
pub struct Module {
    /// LLVM IR, as text. If the program has a `main`, the one that the system calls is in it.
    pub ir: String,
    /// The libraries of C that it asks for with `@link`
    pub links: Vec<String>,
}

/// Why there is no IR: all mistakes that were found, at least one.
#[derive(Clone, Debug)]
pub struct Error {
    pub mistakes: Vec<Diagnostic>,
}

/// A mistake in a program. Shown, it reads as `wyvec` says it.
#[derive(Clone, Debug)]
#[non_exhaustive]
pub struct Diagnostic {
    pub message: String,
    pub notes: Vec<String>,
    /// `WVN050` and the like
    pub code: Option<&'static str>,
    pub file: String,
    /// From 1 on, or `None` if it is about all of the program
    pub line: Option<u64>,
    /// It is right, but the compiler cannot do it yet.
    pub unsupported: bool,
    shown: String,
}

impl fmt::Display for Diagnostic {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(self.shown.trim_end())
    }
}

impl fmt::Display for Error {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        for (k, m) in self.mistakes.iter().enumerate() {
            write!(f, "{}{m}", if k > 0 { "\n" } else { "" })?;
        }
        Ok(())
    }
}

impl std::error::Error for Error {}

/// A program in one text. Mistakes are said to be in `main.wyv`.
pub fn compile(source: &str, target: Target) -> Result<Module, Error> {
    compile_files(&[("main.wyv", source)], target)
}

/// A program in several texts, each with the name by which the others `#import` it. The first is where it starts. Nothing is read
/// from the disk, so there are no packages.
pub fn compile_files(files: &[(&str, &str)], target: Target) -> Result<Module, Error> {
    let given: Vec<(String, String)> = files.iter().map(|f| (f.0.into(), f.1.into())).collect();
    let Some(first) = given.first().map(|f| f.0.clone()) else { return Err(alone("", "there is no file".into())) };
    with_stack(move || work(Files { given, ..Files::none() }, &first, target, |f, name| f.load_given(name)))
}

/// A program on the disk, with all that it imports and its packages.
pub fn compile_path(path: impl AsRef<std::path::Path>, target: Target) -> Result<Module, Error> {
    let name = path.as_ref().to_string_lossy().into_owned();
    with_stack(move || work(Files::none(), &name, target, |f, name| f.load(name)))
}

fn alone(file: &str, message: String) -> Error {
    let shown = format!("error: {message}");
    Error {
        mistakes: vec![Diagnostic {
            message,
            notes: Vec::new(),
            code: None,
            file: file.into(),
            line: None,
            unsupported: false,
            shown,
        }],
    }
}

fn work(
    mut files: Files,
    name: &str,
    target: Target,
    load: impl FnOnce(&mut Files, &str) -> Result<(), Stop>,
) -> Result<Module, Error> {
    let wasm = target == Target::Wasm32Wasip1;
    files.narrow = wasm;
    // what every processor of the kind has, by the names of `@available`
    let here = if wasm { Vec::new() } else { vec![String::from("arm64")] };
    let read = match load(&mut files, name) {
        Err(Stop::System(why)) => return Err(alone(name, why)),
        Err(Stop::Wrong(m)) => Err(vec![m]),
        Ok(()) => files.join().map_err(|m| vec![m]),
    };
    let checked = read
        .map(|j| Program { narrow: wasm, here: here.clone(), ..Program::of(j) })
        .and_then(|p| p.clone().checked().map(|prog| (links(&p), prog)));
    let (links, prog) = checked.map_err(|ms| Error { mistakes: ms.iter().map(|m| said(&files, m, name)).collect() })?;
    let ir = match target {
        Target::Wasm32Wasip1 => wasi::module(name, &prog)
            .map_err(|whys| Error { mistakes: whys.into_iter().flat_map(|w| alone(name, w).mistakes).collect() })?,
        Target::Aarch64AppleDarwin => arm(name, &prog, true),
        Target::Aarch64Linux => arm(name, &prog, false),
    };
    Ok(Module { ir, links })
}

/// For any processor of the kind, as `wyvec build --program` makes it on a machine without a matrix unit.
fn arm(name: &str, prog: &Prog, mac: bool) -> String {
    let on = Machine {
        sme: false,
        x86: false,
        masked: false,
        full: true,
        asking: Asking::Pairs,
        scatter: Scatter::Four,
        mac,
        bare: false,
        wasm: false,
        thumb: false,
        riscv: false,
    };
    let main = lookup(prog, "WYVProgram_main").is_some();
    let part = Part {
        linked: false,
        own: best(prog, on.asking, on.x86 && !on.masked),
        copied: Vec::new(),
        declared: Vec::new(),
        reached: BTreeSet::new(),
        inside: false,
        prints: emit::prints(prog),
        args: emit::uses_args(prog),
        main,
    };
    emit::emit_part(name, &part, on)
}

fn links(p: &Program) -> Vec<String> {
    let mut out: Vec<String> = Vec::new();
    for l in p.ifaces.iter().chain(&p.extensions).flat_map(|i| &i.1).filter_map(|s| s.contracts.link.as_ref()) {
        if !out.iter().any(|o| o == l) {
            out.push(l.to_string());
        }
    }
    out
}

fn said(files: &Files, m: &Mistake, name: &str) -> Diagnostic {
    let shown = files.rendered(m, name, false);
    let (file, line) = files.found_at(m, name);
    // as it is shown: the compiler has names of its own for some things
    let mut lines = shown.lines();
    let message = lines.next().and_then(|l| l.split_once(": ")).map_or(String::new(), |l| l.1.into());
    let notes = lines.filter_map(|l| l.strip_prefix("note: ")).map(String::from).collect();
    Diagnostic { message, notes, code: m.code, file: file.into(), line: Some(line), unsupported: m.unsupported, shown }
}

/// The meaning of a program is worked out by recursion, deeper than the stack of a thread may be.
#[cfg(not(target_family = "wasm"))]
fn with_stack<T: Send>(f: impl FnOnce() -> T + Send) -> T {
    join_with_stack(1 << 30, f, || ()).0
}

#[cfg(target_family = "wasm")]
fn with_stack<T>(f: impl FnOnce() -> T) -> T {
    f()
}

/// Both at the same time, the first with a stack of its own. The compiler calls it, too: Rattle has it in its `std`.
#[cfg(not(target_family = "wasm"))]
pub(crate) fn join_with_stack<A: Send, B>(
    stack: usize,
    first: impl FnOnce() -> A + Send,
    second: impl FnOnce() -> B,
) -> (A, B) {
    std::thread::scope(|s| {
        let a = std::thread::Builder::new().stack_size(stack).spawn_scoped(s, first).expect("cannot start a thread");
        let b = second();
        (a.join().unwrap_or_else(|e| std::panic::resume_unwind(e)), b)
    })
}

/// There is one thread: one after the other.
#[cfg(target_family = "wasm")]
pub(crate) fn join_with_stack<A, B>(_: usize, first: impl FnOnce() -> A, second: impl FnOnce() -> B) -> (A, B) {
    (first(), second())
}
