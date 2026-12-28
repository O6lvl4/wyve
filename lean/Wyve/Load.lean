import Std.Data.HashMap
import Wyve.Elab
/-
  `#import "Ball.wyv"`: a program of several files.

  All of them together are one program, checked and proven as one. What a file may
  use of another is up to its own imports: those of an imported file do not count.
  A line number says which file it is in, see `Diag.place`.
-/
namespace Wyve

/-- A file as it was read. The first is the one `wyvec` was given. -/
structure Source where
  /-- as the messages call it -/
  shown : System.FilePath
  /-- without links and `..`: the same file is read once, whatever it is called -/
  real : System.FilePath
  text : String
  /-- the numbers of the files it imports -/
  sees : List Nat := []
  tokens : List Tok := []
  deriving Inhabited

/-- The imports a file starts with, and the rest. -/
def imports : List Tok → List (String × Nat) × List Tok
  | ⟨.import p, l⟩ :: ts => let (is, ts) := imports ts; ((p, l) :: is, ts)
  | ts => ([], ts)

/-- Read `file` and all it imports, each once. They may import each other. What was read
    stays in `all`, to say where something is wrong. -/
partial def loadTo (all : IO.Ref (Array Source)) (file : System.FilePath) : ExceptT Diag IO Unit := do
  let mut files : Array Source := #[{ shown := file, real := ← IO.FS.realPath file, text := ← IO.FS.readFile file }]
  let mut k := 0
  while k < files.size do
    all.set files
    let f := files[k]!
    let (asked, tokens) := imports (← ExceptT.mk (pure (tokensOf f.text (k * fileLines + 1)))).toList
    let mut sees : List Nat := []
    for (path, line) in asked do
      let no {α} (msg : String) (notes : List String := []) : ExceptT Diag IO α := throw { msg, line, notes }
      let p := System.FilePath.mk path
      if p.isAbsolute then no "an import is a path from the file it is in, not from the root of the disk"
      unless p.extension == some "wyv" do no s!"`{path}` is not a `.wyv` file"
      let shown := (f.shown.parent.getD "." / p).normalize
      let shown := if shown.toString.startsWith "./" then System.FilePath.mk (shown.toString.drop 2).toString else shown
      unless ← shown.pathExists do no s!"there is no file `{shown}`"
      if ← shown.isDir then no s!"`{shown}` is a directory"
      -- some systems find it by another spelling, and others do not
      let real ← IO.FS.realPath shown
      let name := shown.fileName.getD ""
      let there := (← (shown.parent.getD ".").readDir).map (·.fileName)
      unless there.contains name do
        no s!"there is no file `{shown}`" ((there.toList.filter (·.toLower == name.toLower)).map (s!"there is one called `{·}`"))
      let j ← match files.findIdx? (·.real == real) with
        | some j => pure j
        | none =>
          files := files.push { shown, real, text := ← IO.FS.readFile shown }
          pure (files.size - 1)
      if j == k then no "a file cannot import itself"
      if sees.contains j then no s!"`{path}` is imported twice"
      sees := sees ++ [j]
    files := files.set! k { f with sees, tokens }
    k := k + 1
  all.set files

def load (file : System.FilePath) : IO (Array Source × Option Diag) := do
  let all ← IO.mkRef #[]
  let r ← (loadTo all file).run
  return (← all.get, match r with | .ok _ => none | .error d => some d)

/-- One module of all the files. A name from a file that is not imported is an error, though
    some other file brings it into the program. -/
def join (files : Array Source) : Except Diag Module := do
  let mut m : Module := { ifaces := [], impls := [] }
  for f in files do
    m := (← (parseModule m).run f.tokens).1
  -- a single file has nobody else's names in it
  if files.size < 2 then return m
  let names := Std.HashMap.ofList (m.ifaces.map fun (n, _, l) => (n, l / fileLines))
  for (f, k) in files.toList.zipIdx do
    for t in f.tokens do
      if let .ident n := t.kind then
        if let some j := names[n]? then
          unless j == k || f.sees.contains j do
            throw { msg := s!"`{n}` is declared in {files[j]!.shown}, which this file does not import", line := t.line }
  return { m with sees := files.toList.map (·.sees) }

/-- Put the names of the files into a text with places. -/
def places (files : Array Source) (text : String) : String :=
  match text.splitOn "⟦" with
  | [] => ""
  | a :: rest => a ++ String.join (rest.map fun s => match s.splitOn "⟧" with
    | p :: more => (match p.splitOn ":" with
        | [k, l] => match k.toNat?.bind (files[·]?) with | some f => s!"{l} of {f.shown}" | none => p
        | _ => p) ++ "⟧".intercalate more
    | [] => "")

def Diag.renderIn (d : Diag) (files : Array Source) (file : String) : String :=
  let shown := match files[d.line / fileLines]? with | some f => f.shown.toString | none => file
  places files ({ d with line := d.line % fileLines }.render (if d.line < fileLines then file else shown))

end Wyve
