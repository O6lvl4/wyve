import Wyve.Constants
import Wyve.Packages
/-! What Lean makes of constants, manifests and locks, in the words of `settle/main.rt`. For compare_settle.py. -/
open Wyve

def literal : SExpr → String
  | .int n => s!"{n}" | .neg (.int n) => s!"-{n}" | .bool b => if b then "YES" else "NO"
  | .float b => s!"f{b}" | .double b => s!"d{b}"
  | .string b => b.foldl (fun s x => s ++ s!" {x.toNat}") "text" | _ => "?"

def said (r : Except Diag String) : String := match r with
  | .ok s => s | .error d => s!"error {d.line} {d.msg}{String.join (d.notes.map (" | " ++ ·))}"

def main (args : List String) : IO Unit := do
  for file in (← IO.FS.lines args.head!) do
    let text ← IO.FS.readFile file
    let consts := said do
      let m ← parse text
      return " ".intercalate (m.consts.map fun (n, e) => s!"{n}={literal e}")
    let manifest := said do
      let m ← readManifest text 1
      return s!"{m.name} {m.address.getD "-"} {m.last}{String.join (m.needs.map fun n => s!" ({n.line} {n.name} {match n.origin with | .folder p => s!"at {p}" | .address a v => s!"{v} {a}"})")}"
    let lock := match readLock text with | .ok l => writeLock l | .error e => s!"error {e}"
    IO.FS.writeFile (file ++ ".lean") (s!"{consts}\n{manifest}\n{lock}\n{Sha256.hex text.toUTF8} {packageHash [("b", text), ("a", "x"), ("a/c", "")]}\n")
