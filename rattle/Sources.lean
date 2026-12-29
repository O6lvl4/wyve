import Wyve.Sorting
import Wyve.Prelude
import Wyve.EmitFn
import Wyve.Xcode
import Wyve.Peak
/-! Writes what of the compiler in Lean is source text, in Wyve, to `wyve/src/sources`, so that nobody has to
    copy it by hand. `TYPE` in it is for the type at hand. Fails if a text depends on more than is said here. -/
open Wyve Wyve.Sorting

def main (args : List String) : IO Unit := do
  let write (name text : String) := IO.FS.writeFile (System.FilePath.mk args.head! / (name ++ ".wyv")) text
  let wide := orderFor "TYPE" 40
  unless orderFor "TYPE" 33 == wide && orderFor "TYPE" 1000 == wide do throw (.userError "wide")
  let middle := orderFor "TYPE" 20
  unless orderFor "TYPE" 13 == middle && orderFor "TYPE" 32 == middle do throw (.userError "middle")
  let small := orderFor "TYPE" 8
  unless orderFor "TYPE" 12 == small && orderFor "TYPE" 0 == small do throw (.userError "small")
  let numbers := assembled "WYVOrder" "TYPE" 32 [shared, dividing, halving, smallest]
  for (t, _) in typeNames do
    unless orderFor t 8 == numbers.replace "TYPE" t do throw (.userError s!"numbers {t}")
  unless orderFor "Ball" 8 == small.replace "TYPE" "Ball" && orderFor "Ball" 20 == middle.replace "TYPE" "Ball" && orderFor "Ball" 40 == wide.replace "TYPE" "Ball" do throw (.userError "Ball")
  for size in [0, 1, 4, 8, 12, 13, 16, 24, 32, 33, 64, 400] do
    unless keyed "Ball" size == (keyed "TYPE" (if size > 12 then 40 else 8)).replace "TYPE" "Ball" do throw (.userError s!"keyed {size}")
  unless byText "Ball" == (byText "TYPE").replace "TYPE" "Ball" do throw (.userError "byText")
  write "order_wide" wide; write "order_middle" middle; write "order_small" small; write "order_numbers" numbers
  write "keyed_small" (keyed "TYPE" 8); write "keyed_wide" (keyed "TYPE" 40); write "by_text" (byText "TYPE")
  -- in halves, as Rattle makes no proof for a text of 70 KB
  for (t, _) in typeNames do
    let lines := (sortFor t).splitOn "\n"
    write s!"sort_{t}_1" ("\n".intercalate (lines.take (lines.length / 2)) ++ "\n")
    write s!"sort_{t}_2" ("\n".intercalate (lines.drop (lines.length / 2)))
  write "prelude" preludeText
  write "long_order" (longOrder "> 32"); write "short_first" shortFirst; write "short_same" shortSame
  -- what the masked way has instead
  let look := ") {\n        WYVUInteger i = [WYVBytes nearDifferenceOf:"
  unless (preludeText.splitOn ("    if (n > 16" ++ look)).length == 2 do throw (.userError "near")
  unless (preludeText.splitOn (oneWay "> 16")).length == 2 do throw (.userError "one way")
   write "prelude_tables" preludeTables; write "prelude_copy" preludeCopy
  -- the parts of LLVM IR that every program is given as they are
  let ir (name text : String) := IO.FS.writeFile (System.FilePath.mk args.head! / (name ++ ".ll")) text
  let list (l : List (String × String)) := String.join (l.map fun (n, t) => s!";;;; {n}\n{t}\n")
  ir "pool" poolRuntime; ir "pool_raw" poolRaw; ir "pool_move" poolMove; ir "team" teamRuntime; ir "exp" expText
  ir "print" emitPrint; ir "arguments" emitArguments
  ir "main" (emitMain false false); ir "main_args" (emitMain false true); ir "main_prints" (emitMain true false); ir "main_prints_args" (emitMain true true)
  ir "system" (list (emitSystem false)); ir "system_prints" (list (emitSystem true))
  ir "declarations" (list (intrinsics ++ smeIntrinsics ++ vecIntrinsics ++ scanIntrinsics ++ teamIntrinsics ++ systemDeclarations))
  -- and of Xcode projects
  let plain (name text : String) := IO.FS.writeFile (System.FilePath.mk args.head! / name) text
  plain "xcode_build.sh" buildScript; plain "xcode_language.h" languageHeader
  plain "xcode_scheme.xml" (scheme "@NAME@"); plain "xcode_settings.xml" workspaceSettings
  plain "peak.c" peakSupport; plain "peak_unit.c" unitSupport
