import Wyve.Parse
/-! What the lexer in Lean makes of each file, in the words of lexer.wyv. For compare.py. -/
open Wyve

def TokKind.dump : TokKind → String
  | .at n => s!"at {n}"
  | .ident n => s!"word {n}"
  | .int n => s!"int {n}"
  | .float b => s!"float {b}"
  | .double b => s!"double {b}"
  | .string bs => bs.foldl (fun s b => s ++ s!" {b.toNat}") "string"
  | .import p => s!"import {p}"
  | .sym s => s!"symbol {s}"
  | .eof => "end"

/-- `list` names a file a line; what becomes of each goes to the same name with `.lean` added. -/
def main (args : List String) : IO Unit := do
  for file in (← IO.FS.lines args.head!) do
    let text ← IO.FS.readFile file
    let out := match tokensOf text 1 with
      | .ok ts => ts.toList.map fun t => s!"{t.line} {TokKind.dump t.kind}"
      | .error d => [s!"{d.line} error {d.msg}"]
    IO.FS.writeFile (file ++ ".lean") ("\n".intercalate out ++ "\n")
