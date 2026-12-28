#!/usr/bin/env python3
"""Weaken the checker or the lowering, one change at a time, and require that
the proofs stop building. A change that survives is a hole in the theorems.
Works on temporary copies; run after `lake build`."""
import concurrent.futures, shutil, subprocess, sys, tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
V, L, C = "Wyve/Verify.lean", "Wyve/Lower.lean", "Wyve/Cfg.lean"
N, W = "Wyve/Fn.lean", "Wyve/Flow.lean"
MUTANTS = [  # (what, file, from, to)
  ("legal: ignore writes", V, "(b.arr != a.arr || b.idx == a.idx) &&", "true &&"),
  ("legal: ignore reads", V, "l.1 != a.arr || l.2 == a.idx", "true"),
  ("legal: allow invariant write", V, "a.idx.iv && body.all", "body.all"),
  ("effect: ignore reads", V, "a.rhs.loads.all fun l => e.reads.contains l.1", "true"),
  ("effect: ignore writes", V, "e.writes.contains a.arr &&", "true &&"),
  ("gate: skip loops", V, "k.body.all (Stmt.vecOk k)", "true"),
  ("alias: never ask for noalias", V, "u.1 == a.arr || k.isNoalias a.arr || k.isNoalias u.1", "true"),
  ("memory: block numbers reused", "Wyve/Core.lean", "next := m.next + 1", "next := m.next"),
  ("memory: free does nothing", "Wyve/Core.lean", "if c = b then none else m.size c", "m.size c"),
  ("memory: one past the end", "Wyve/Core.lean", "l.2 < n", "l.2 ≤ n"),
  ("bounds: off by one", V, "t.2.off ≤ s", "t.2.off ≤ s + 1"),
  ("bounds: ignore start", V, "0 ≤ lo + t.2.off &&", "true &&"),
  ("bounds: wrong length", V, "n' == n &&", "true &&"),
  ("airborne: lengths optional", V, "Stmt.boundsOk k.bounds k.airborne", "Stmt.boundsOk k.bounds false"),
  ("airborne: limits optional", V, "k.effect.isSome && k.body.all (Stmt.limited k)", "k.effect.isSome"),
  ("gate: allow huge constants", V, "k.body.all Stmt.smallOk &&", "true &&"),
  ("lower: swap operands", L, "[.bin n2 op ra rb]", "[.bin n2 op rb ra]"),
  ("lower: reuse register", L, "lowerExpr b n1\n    (ca ++ cb ++ [.bin", "lowerExpr b n\n    (ca ++ cb ++ [.bin"),
  ("cfg: start one late", C, ".lit (BitVec.ofNat 64 lo)", ".lit (BitVec.ofNat 64 (lo + 1))"),
  ("cfg: step by two", C, "true (.reg (.iv l)) 1]", "true (.reg (.iv l)) 2]"),
  ("cfg: branches swapped", C, ".cbr l (.body l) (.done l)", ".cbr l (.done l) (.body l)"),
  ("cfg: phi keeps old value", C, "(.body l, .reg (.next l))", "(.body l, .reg (.iv l))"),
  ("cfg: test forgets offset", C, ".ult l (.reg (.test l)) (.size n)", ".ult l (.reg (.iv l)) (.size n)"),
  ("cfg: loop number reused", C, "(tag + c.length) (l + 1)", "(tag + c.length) l"),
  ("fn: length not vouched for", N, "fn.body.reads.all fun p => fn.arrays.lookup p.1 == some p.2", "true"),
  ("fn: writes not declared", N, "fn.body.writes.all fun p => ws.contains p.1 || fn.isBuf p.1", "true"),
  ("fn: index one past the end", N, "if i.toNat < (env.size len).toNat then", "if i.toNat ≤ (env.size len).toNat then"),
  ("flow: no index check", W, "if i.ult (env.size len) then", "if true then"),
  ("flow: while inverted", W, ".cbr rc k e⟩", ".cbr rc e k⟩"),
  ("flow: if inverted", W, ".cbr rc k (k + 1)⟩", ".cbr rc (k + 1) k⟩"),
  ("flow: loop runs once", W, "lowerS b k s (k + 1)", "lowerS b k e (k + 1)"),
  ("flow: label reused", W, "lowerS b (k + 1) e k1", "lowerS b (k + 1) e (k + 2)"),
  ("flow: operands swapped", W, "[.bin t op n2 ra rb]", "[.bin t op n2 rb ra]"),
  ("flow: register reused", W, "let (cv, rv, _) := lowerE v n1", "let (cv, rv, _) := lowerE v 0"),
  ("flow: falls off quietly", W, "if fn.ret.isNone && fn.gives.isNone && fn.hands.isEmpty then .ret else .trap", ".ret"),
  ("call: lengths not checked", N, "≤ (env.size m).toNat\n    | _ => false", "≤ (env.size m).toNat || true\n    | _ => false"),
  ("call: length check not asked for", N, "| some len => c.checks.contains (b.1, b.2, len)) &&", "| some _ => true) &&"),
  ("call: callee's writes ignored", N, "ws'.all fun x => (c.passed x).any fun a => ws.contains a || fn.isBuf a) &&", "true) &&"),
  ("call: any kernel", N, "| .kernel k => k.1.body.all (Stmt.boundsOk k.1.bounds true) &&", "| .kernel k =>"),
  ("call: result lost", W, "s.frame.receive c v m", "s.frame.receive c none m"),
  ("call: skips its return point", W, ".call c rs e⟩", ".call c rs s⟩"),
  ("call: argument registers reused", W, "let (cs, rs, n2) := lowerArgs as n1\n    (c ++ cs, .val t r :: rs, n2)", "let (cs, rs, n2) := lowerArgs as n\n    (c ++ cs, .val t r :: rs, n2)"),
  ("buffer: never freed", N, ".ok (v, m.release a b)", ".ok (v, m)"),
  ("buffer: frees too much", "Wyve/Core.lean", "if a ≤ c ∧ c < b then none", "if a ≤ c + 1 ∧ c < b then none"),
  ("buffer: names may clash", N, "(ls.all fun p => p.1 != b.name && p.2 != b.size) &&", "true &&"),
  ("buffer: length may read memory", N, "b.len.loads.isEmpty &&", "true &&"),
  ("buffer: any length", N, "if n.toNat < 2 ^ 62 then\n        allocBufs", "if true then\n        allocBufs"),
  ("buffer: same block twice", N, "(env.add b (m.next, 0) n) ((m.alloc", "(env.add b (0, 0) n) ((m.alloc"),
  ("slice: start not counted", N, "off.toNat + ((bindEnv", "((bindEnv"),
  ("slice: wrong pointer checked", N, "c.checks.contains (b.1, b.2, len)", "c.checks.any fun q => q.2 == (b.2, len)"),
  ("fma: factors dropped", "Wyve/Lower.lean", "[.fma n3 ra rb rc]", "[.fma n3 ra ra rc]"),
  ("fma: flow operands mixed", W, "[.fma n3 ra rb rc]", "[.fma n3 ra rc rb]"),
  ("bits: shift too far", N, "if b.toNat < w then .ok (a <<< b.toNat) else .error .trap", "if b.toNat < w then .ok (a <<< b.toNat) else .error .wild"),
  ("cast: from the wrong register", W, "[.conv a b n1 ra]", "[.conv a b n1 (.reg a n1)]"),
  ("cast: not run", W, "do return s.put b d (← convert o a b (v.eval o s.regs))", ".ok s"),
  ("types: wrong comparison", W, "s.put .bool d (compare o t c (a.eval o s.regs) (b.eval o s.regs))", "s.put .bool d (compare o t c (b.eval o s.regs) (a.eval o s.regs))"),
  ("types: cell cut short", N, "  | .i32, b | .f32, b => b.setWidth 64\n", "  | .i32, b | .f32, b => (b.setWidth 16).setWidth 64\n"),
  ("sme: nothing to add", "Wyve/Outer.lean", "[(.lit 1, .arg u.depth), ", "["),
  ("buffer: data into another block", N, "((m.alloc n.toNat 0).1.fill m.next ", "((m.alloc n.toNat 0).1.fill 0 "),
  ("opt: a sum may start anywhere", "Wyve/Opt.lean", ".bin .i64 .shr (.var .i64 s) (.i64 61)", ".bin .i64 .shr (.var .i64 s) (.i64 63)"),
  ("opt: any number of terms", "Wyve/Opt.lean", "(.bin .u64 .shr (.var .u64 h) (.u64 31))", "(.bin .u64 .shr (.var .u64 h) (.u64 33))"),
  ("opt: terms of any size", "Wyve/Opt.lean", "(t = .i32 ∨ t = .u8)", "(t = .i32 ∨ t = .i64)"),
  ("opt: a counter may overtake", "Wyve/Opt.lean", "| some (_, h), some (l, _) => decide (h ≤ l)", "| some (_, _), some (_, _) => true"),
  ("opt: a branch forgotten", "Wyve/Opt.lean", "some (min l l', max h h')", "some (l, h)"),
  ("opt: an inner loop forgotten", "Wyve/Opt.lean", "if b.moves x = some (0, 0) then some (0, 0) else none", "some (0, 0)"),
  ("opt: a call's result forgotten", "Wyve/Opt.lean", "if c.dst = some (.u64, x) ∨ c.bind.map (fun b => lengthName b.1) = some x ∨ x ∈ c.takes.map (·.2) ∨ (.u64, x) ∈ c.also then none else some (0, 0)", "some (0, 0)"),
  ("growing: may get shorter", N, "if (f.env.size (sizeName x)).toNat ≤ (f.vars.get .u64 n).toNat then do", "if true then do"),
  ("growing: moved without its elements", N, "{ g with mem := g.mem.fill f.mem.next cells }", "{ g with mem := g.mem.fill (f.mem.next + 1) cells }"),
  ("size: of an array that is gone", W, "s.put .u64 d (s.frame.size arr len)", "s.put .u64 d (s.frame.env.size len)"),
  ("pool: closed arrays kept", N, "f.gone y || decide (level < f.level y)", "f.gone y"),
  ("pool: frees too little", N, "mem := f.mem.release b f.mem.next", "mem := f.mem.release (b + 1) f.mem.next"),
  ("pool: an array returned past its end", N, "decide (off.toNat + n.toNat ≤ (f.env.size len).toNat)", "decide (n.toNat ≤ (f.env.size len).toNat)"),
  ("pool: a buffer returned", N, "fn.body.returns.all fun (x, _) => !tied.contains x", "true"),
  ("handed back: may be gone", N, "if xs.all fun x => !f.gone x.1 then", "if true then"),
  ("handed back: of any length", N, "(f.env.ptr x, f.env.size (sizeName x), f.vars", "(f.env.ptr x, f.env.size (sizeName x) + 1, f.vars"),
  ("handed back: may lead into a buffer", N, "  | .hand _ xs _ => xs.map fun x => (x.1, sizeName x.1)\n  | _ => []\n\n/-- Does it only", "  | _ => []\n\n/-- Does it only"),
  ("taken back: may lead into a buffer", N, "tied.contains x || c.places.all fun | .ptr a _ => !tied.contains a | _ => true) &&", "true) &&"),
  ("returned to it: may lead into a buffer", N, "tied.contains x || c.args.all fun | .ptr a _ => !tied.contains a | _ => true) &&", "true) &&"),
  ("handed back: may be what came only to be read", N, "  (fn.bounds.all fun b => fn.yields b.1 || tied.contains b.1) &&\n", ""),
  ("taken back: from one that hands back nothing", N, "    (c.takes.isEmpty || !d.hands.isEmpty) &&\n", ""),
  ("second name: may lead into a buffer", N, "(fn.body.named.all fun q => tied.contains q.1.1 || !tied.contains q.2.1)", "true"),
  ("second name: of any length", N, "  | .name _ _ _ a an => [(a, an)]\n", "  | .name _ _ _ _ _ => []\n"),
  ("count: a call may change it", "Wyve/Opt.lean", " ∨ x ∈ c.takes.map (·.2) ∨", " ∨"),
  ("struct: a returned field may be a count", "Wyve/Opt.lean", " ∨ (.u64, x) ∈ c.also then none", " then none"),
  ("struct: the other fields forgotten", W, "| .hand v xs more => some (s.frame.hand v xs more)", "| .hand v xs _ => some (s.frame.hand v xs [])"),
  ("struct: lowered without them", W, "[], .hand v xs more⟩], k)", "[], .hand v xs []⟩], k)"),
  ("system: what was asked is lost", N, "let out := e :: m.out", "let out := [e]"),
  ("system: may fill any memory", N, "&& (op.room env).all m.valid then", "then"),
  ("system: is shown any memory", N, "if (op.given env).all m.valid && ", "if "),
  ("system: fills without a bound", N, 'if op.fills then [("into", "count")] else []', "[]"),
  ("system: a byte too many", N, "(List.range (env.size n).toNat)", "(List.range ((env.size n).toNat + 1))"),
  ("count: any variable", "Wyve/Opt.lean", "p.1 ≠ zero ∧ p.2 = i).map", "p.1 ≠ zero).map"),
  ("count: grown twice", "Wyve/Opt.lean", "(L.filter fun x => a.moves x = some (0, 0))", "L"),
  ("square: a loop from anywhere", "Wyve/Opt.lean", "if a = i ∧ b = i ∧ j ≠ i ∧ j ≠ h then", "if a = i ∧ j ≠ i ∧ j ≠ h then"),
  ("square: to anywhere", "Wyve/Opt.lean", "if a = j ∧ b = h ∧ r.straight then", "if a = j ∧ r.straight then"),
  ("square: of any size", "Wyve/Opt.lean", "(.u64 0x100000000)) (.while c b')", "(.u64 0x1000000000)) (.while c b')"),
  ("square: the end may move", "Wyve/Opt.lean", "if b.rests h && b.binds", "if b.binds"),
  ("square: the wrong way round", "Wyve/Opt.lean", "(.ite c a r) (.ite c a' r)", "(.ite c a' r) (.ite c a r)"),
  ("floor: not only from 0", "Wyve/Opt.lean", "(F.filter fun p => p.2 = zero ∧ p.1 ≠ x).map fun p => (p.1, x)", "(F.filter fun p => p.1 ≠ x).map fun p => (p.1, x)"),
  ("told: later, though the smaller one moved", "Wyve/Opt.lean", "decide (a.moves p.1 = some (0, 0)) && decide (a.moves p.2 = some (0, 0))", "decide (a.moves p.2 = some (0, 0))"),
  ("told: later, though the larger one moved", "Wyve/Opt.lean", "decide (a.moves p.1 = some (0, 0)) && decide (a.moves p.2 = some (0, 0))", "decide (a.moves p.1 = some (0, 0))"),
  ("count: any step", "Wyve/Opt.lean", "if y ∈ L ∧ k = 1 then", "if y ∈ L then"),
  ("sme: tile rows and columns mixed", "Wyve/Outer.lean", "(.op (.mopa 1 (r 0) (c 1) 0 3))", "(.op (.mopa 2 (r 0) (c 1) 0 3))"),
  ("sme: factors swapped", "Wyve/Outer.lean", "(.op (.mopa 0 (r 0) (c 0) 0 2))", "(.op (.mopa 0 (r 0) (c 0) 2 0))"),
  ("sme: predicate dropped", "Wyve/Outer.lean", "(.op (.mopa 3 (r 1) (c 1) 1 3))", "(.op (.mopa 3 (r 1) (c 0) 1 3))"),
  ("sme: second half not stored", "Wyve/Outer.lean", ".seq (u.eachRow .storeRow 0) (u.eachRow .storeRow 1)", "u.eachRow .storeRow 0"),
  ("sme: block not loaded", "Wyve/Outer.lean", ".seq (.seq (u.eachRow .loadRow 0) (u.eachRow .loadRow 1)) <|", ".seq (u.eachRow .loadRow 0) <|"),
  ("sme: blocks too tall", "Wyve/Outer.lean", "(.arg u.rows, .mul (.lit 2) .vl)", "(.arg u.rows, .mul (.lit 4) .vl)"),
  ("sme: rows may overlap", "Wyve/Outer.lean", "(.arg u.cols, .arg u.stride),", ""),
  ("sme: column unchecked", "Wyve/Outer.lean", "(.arg u.cols, .arg u.stride),\n   (.arg u.col, .sub (.arg u.stride) (.arg u.cols))]", "(.arg u.cols, .arg u.stride)]"),
  ("sme: counter may be a size", "Wyve/Outer.lean", "all fun x => x != u.p && x != u.i && x != u.j", "all fun x => x != u.p && x != u.i"),
  ("sme: any shape", "Wyve/Sme.lean", "if h : x = y then some ⟨by rw [h]⟩ else none\n  | _, .u64", "if h : x = x then some ⟨by rw [h]⟩ else none\n  | _, .u64"),
  ("product: wrong tile", "Wyve/Product.lean", "(u.colPred 4 t) 4 t)", "(u.colPred 4 t) 4 0)"),
  ("product: tiles not zeroed", "Wyve/Product.lean", ".seq (.op .zero) (.seq (.loop (.arg u.inner) (u.addStep copied)) u.finish)", "(.seq (.loop (.arg u.inner) (u.addStep copied)) u.finish)"),
  ("product: leftovers forgotten", "Wyve/Product.lean", ".div (.add a (.sub b (.lit 1))) b", ".div a b"),
  ("product: too many rows at a time", "Wyve/Product.lean", ".min (.lit 16) (upTo", ".min (.lit 17) (upTo"),
  ("product: too little room for a", "Wyve/Product.lean", "leftSize : Ix := .mul many (.arg u.inner)", "leftSize : Ix := .mul four (.arg u.inner)"),
  ("product: too little room for b", "Wyve/Product.lean", ".mul (.mul (upTo (.arg u.cols) four) four) (.arg u.inner)", ".mul (.arg u.cols) (.arg u.inner)"),
  ("product: predicate dropped", "Wyve/Product.lean", ".storeRow t .i (u.colPred 4 t)", ".storeRow t .i ⟨.lit 0, .vl⟩"),
  ("product: b not copied", "Wyve/Product.lean", "(.seq u.copyRight (u.main true))", "(u.main true)"),
  ("product: a name for a copy", "Wyve/Product.lean", "x != Product.left && x != Product.right", "x != Product.left"),
  ("shares: columns named as the rows", "Wyve/Product.lean", "u.rows != u.cols &&", "true &&"),
  ("shares: a is b", "Wyve/Product.lean", "u.a != u.b &&", "true &&"),
  ("shares: c is b", "Wyve/Product.lean", "&& u.b != u.c\n", "&& true\n"),
  ("product: the sum may be a size", "Wyve/Product.lean", "all fun x => x != u.sum", "all fun x => true"),
  ("turn: not the last columns", "Wyve/Transpose.lean", ".div (.add (.arg u.cols) (.sub .vl (.lit 1))) .vl", ".div (.arg u.cols) .vl"),
  ("turn: predicate dropped", "Wyve/Transpose.lean", ".loadRow q .i ⟨.mul .up .vl, .arg u.cols⟩", ".loadRow q .i ⟨.lit 0, .vl⟩"),
  ("turn: wrong tile", "Wyve/Transpose.lean", ".storeCol q .i", ".storeCol 0 .i"),
  ("turn: no guard", "Wyve/Transpose.lean", "[(.arg u.rows, .mul (.lit 2) .vl)]", "[]"),
  ("turn: may alias itself", "Wyve/Transpose.lean", "u.p != u.i &&", "true &&"),
  ("small: larger than asked for", "Wyve/Opt.lean", "(.u64 0x1000000000000)) (b.light L) b", "(.u64 0x8000000000000000)) (b.light L) b"),
  ("small: changed since it was asked", "Wyve/Opt.lean", "(b.light (L.filter a.rests))", "(b.light L)"),
  ("small: one is not asked about", "Wyve/Opt.lean", "| x :: xs => .bin .u64 .or (.var .u64 x) (orOf xs)", "| _ :: xs => orOf xs"),
  ("rounds: too many", "Wyve/Opt.lean", "b.fits L 7 (2 ^ 32) then", "b.fits L 3 (2 ^ 32) then"),
  ("rounds: asked for less", "Wyve/Opt.lean", "(.u64 0x100000000)) (b.turn L c 7)", "(.u64 0x10000000000)) (b.turn L c 7)"),
  ("rounds: the end is not looked for", "Wyve/Opt.lean", ".seq (b.light L) (.ite c (b.turn L c j) .skip)", ".seq (b.light L) (b.turn L c j)"),
  ("rounds: a sum grows less", "Wyve/Opt.lean", "| some x, some y => some (x * y) |", "| some x, some y => some (max x y) |"),
  ("scan: some passed over", "Wyve/Scan.lean", "Look.run ok p n (.each w) g (k + w)", "Look.run ok p n (.each w) g (k + w + 1)"),
  ("scan: past the end", "Wyve/Scan.lean", "  | .each w, g + 1, k =>\n    if w ≤ n - k then match vector ok p k w with\n      | none => none\n      | some (some r) =>", "  | .each w, g + 1, k =>\n    if k < n then match vector ok p k w with\n      | none => none\n      | some (some r) =>"),
  ("scan: last ones not seen", "Wyve/Scan.lean", ".skim 64, .over 32, .last 32]", ".skim 64, .over 32]"),
  ("scan: a first look past the end", "Wyve/Scan.lean", "  | .once w, _ + 1, k =>\n    if w ≤ n - k then", "  | .once w, _ + 1, k =>\n    if k < n then"),
  ("scan: going over, then past the end", "Wyve/Scan.lean", "    if w < n - k then", "    if k < n then"),
  ("scan: going over skips one", "Wyve/Scan.lean", "(.over w) g (k + w)", "(.over w) g (k + w + 1)"),
  ("scan: the last ones but one", "Wyve/Scan.lean", "vector ok p (n - w) w", "vector ok p (n - w - 1) w"),
  ("scan: a first look skips one", "Wyve/Scan.lean", "some none => some (.ok (k + w))", "some none => some (.ok (k + w + 1))"),
  ("scan: the wide loop's end on short ones", "Wyve/Scan.lean", "if wide = true ∧ 128 ≤ n then", "if wide = true ∧ 12 ≤ n then"),
  ("scan: two at once on too few", "Wyve/Scan.lean", "if 32 < n then", "if 24 < n then"),
  ("scan: last before the start", "Wyve/Scan.lean", "if 16 ≤ n then", "if 12 ≤ n then"),
  ("scan: arrays of any length", "Wyve/Scan.lean", "u.arrays.all fun a => (a, u.n) ∈ fn.bounds", "true"),
  ("scan: loop variable may be the length", "Wyve/Scan.lean", "u.i != u.n &&", "true &&"),
  ("scan: any one test", "Wyve/Scan.lean", "u.tests.all (Test.passes", "u.tests.any (Test.passes"),
  ("join: read unchecked", N, "  | .join _ _ a an b bn => [(a, an), (b, bn)]\n  | .grow", "  | .join _ _ a an _ _ => [(a, an)]\n  | .grow"),
  ("growing: read unchecked", N, "  | .grow _ _ x _ => [(x, sizeName x)]\n  | .open _", "  | .grow _ _ x _ => []\n  | .open _"),
  ("exp: lowered to something else", "Wyve/Lower.lean", "(ca ++ [.exp n1 ra], .reg n1, n1 + 1)", "(ca ++ [.neg n1 ra], .reg n1, n1 + 1)"),
  ("exp: lost on the way to the graph", "Wyve/Cfg.lean", "  | .exp d a => [.exp d a]", "  | .exp d a => [.neg d a]"),
  ("proof: sorry", "Wyve/Proofs/Lower.lean", "  | nil => rfl", "  | nil => sorry"),
]

for what, file, a, _ in MUTANTS:
    n = (HERE / file).read_text().count(a)
    if n != 1: sys.exit(f"{what}: pattern found {n} times")

# `mutate.py 1/2` and `mutate.py 2/2` do half of them each.
if len(sys.argv) > 1:
    part, of = map(int, sys.argv[1].split("/"))
    MUTANTS = MUTANTS[part - 1::of]

def builds(change):
    with tempfile.TemporaryDirectory() as d:
        copy = Path(d) / "lean"
        shutil.copytree(HERE, copy)
        if change:
            what, file, a, b = change
            text = (copy / file).read_text()
            (copy / file).write_text(text.replace(a, b))
        return subprocess.run(["lake", "build", "Wyve.Proofs.Audit"], cwd=copy, capture_output=True).returncode == 0

if not builds(None): sys.exit("the unmodified proofs do not build")
with concurrent.futures.ThreadPoolExecutor(4) as pool:
    alive = [m[0] for m, ok in zip(MUTANTS, pool.map(builds, MUTANTS)) if ok]
for m in alive: print(f"SURVIVED {m}")
print(f"{len(MUTANTS) - len(alive)}/{len(MUTANTS)} mutants rejected")
sys.exit(bool(alive))
