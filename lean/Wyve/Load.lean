import Std.Data.HashMap
import Std.Data.HashSet
import Wyve.Elab
import Wyve.Packages
/-
  Programs of several files and packages.

  `#import "Ball.wyv"` brings in another file of the same package, `@import Physics;` a
  package that `Package.wyv` names. All files together are one program, checked and proven
  as one. What a file may use of the others is up to its own imports: those of an imported
  file do not count.

  Outside the package that `wyvec` was asked to compile, the interface `World` of `Physics`
  is called `Physics$World` from here on, so names in two packages never meet. A file says
  `World`, and its imports decide which one that is.

  A line number says which file it is in, see `lineText`.
-/
namespace Wyve

/-- `@import Physics (World as PhysicsWorld);` -/
structure Import where
  package : String
  /-- the name there, and here -/
  renamed : List (String × String)
  line : Nat
  /-- the number of the package -/
  to : Nat := 0
  deriving Inhabited

/-- A file as it was read. The first is the one `wyvec` was given. -/
structure Source where
  /-- as the messages call it -/
  shown : System.FilePath
  /-- without links and `..`: the same file is read once, whatever it is called -/
  real : System.FilePath
  text : String
  /-- the number of its package, if it is in one -/
  package : Option Nat := none
  /-- the numbers of the files it imports -/
  sees : List Nat := []
  packages : List Import := []
  tokens : List Tok := []
  deriving Inhabited

/-- What `Package.wyv` says. -/
structure Package where
  name : String
  /-- what it goes by in the program: the name, with a number if two have the same -/
  unique : String
  shown : System.FilePath
  real : System.FilePath
  /-- where it was fetched from; none for one in a folder of the user's own -/
  fetched : Option String := none
  needs : List Need := []
  /-- the files in its folder itself, which is what others see of it. Read when one asks. -/
  face : List Nat := []
  opened : Bool := false
  deriving Inhabited

structure Files where
  files : Array Source := #[]
  packages : Array Package := #[]
  /-- where fetched packages are kept, and what `Package.lock` says of them -/
  store : Option System.FilePath := none
  locked : List Locked := []
  /-- is that lock another package's? -/
  asked : Bool := false
  deriving Inhabited

/-- What stays is known also when something went wrong, to say where. -/
abbrev Load := ReaderT (IO.Ref Files) (ExceptT Diag IO)

def getFiles : Load Files := do (← read).get
def changeFiles (f : Files → Files) : Load Unit := do (← read).modify f
def wrong {α} (line : Nat) (msg : String) (notes : List String := []) : Load α := throw { msg, line, notes }
def lift {α} (e : Except Diag α) : Load α := fun _ => ExceptT.mk (pure e)

/-- Take in a file, and say its number. -/
def addFile (shown real : System.FilePath) (package : Option Nat) : Load Nat := do
  let fs ← getFiles
  if let some j := fs.files.findIdx? (·.real == real) then return j
  let text ← IO.FS.readFile shown
  changeFiles fun fs => { fs with files := fs.files.push { shown, real, text, package } }
  return fs.files.size

/-- Where fetched packages are kept: `WYVE_PACKAGES`, or `packages` in the cache. -/
def storeDir : IO (Option System.FilePath) := do
  if let some d ← IO.getEnv "WYVE_PACKAGES" then
    if !d.isEmpty then return some d
  if let some d ← IO.getEnv "WYVE_CACHE" then
    if !d.isEmpty then return some (System.FilePath.mk d / "packages")
  if let some d ← IO.getEnv "XDG_CACHE_HOME" then
    if !d.isEmpty then return some (System.FilePath.mk d / "wyve" / "packages")
  return (← IO.getEnv "HOME").map fun h => System.FilePath.mk h / ".cache" / "wyve" / "packages"

def Locked.folder (l : Locked) : System.FilePath := System.mkFilePath ((l.address ++ "@" ++ toString l.version).splitOn "/")

/-- Everything in a folder, as the hash sees it. -/
partial def filesUnder (dir : System.FilePath) (path : String := "") : IO (List (String × String)) := do
  let mut out := []
  for e in ← dir.readDir do
    let p := path ++ e.fileName
    if ← e.path.isDir then out := out ++ (← filesUnder e.path (p ++ "/"))
    else out := out ++ [(p, ← IO.FS.readFile e.path)]
  return out

/-- The package whose folder this is. -/
def openPackage (shown real : System.FilePath) (fetched : Option String := none) : Load Nat := do
  let fs ← getFiles
  if let some k := fs.packages.findIdx? (·.real == real) then return k
  let j ← addFile (shown / manifest) (real / manifest) none
  let text := (← getFiles).files[j]!.text
  let { name, needs, .. } ← lift (readManifest text (j * fileLines + 1))
  if (coreWords ++ helperWords).any (fun (n, w) => n == name || w == name) then wrong (j * fileLines + 1) s!"`{name}` is the language's own name"
  let same := (fs.packages.filter (·.name == name)).size
  let unique := if same == 0 then name else s!"{name}${same + 1}"
  changeFiles fun fs => { fs with packages := fs.packages.push { name, unique, shown, real, needs, fetched } }
  return fs.packages.size

/-- The package a folder belongs to: the nearest `Package.wyv`, upwards. -/
partial def packageOf (shown real : System.FilePath) : Load (Option Nat) := do
  if ← (real / manifest).pathExists then return some (← openPackage shown real)
  match real.parent with
  | some up => if up == real || up.toString.isEmpty then return none else packageOf (shown / "..").normalize up
  | none => return none

/-- Without `./` and `a/..`, where that is only spelling. -/
def tidy (p : System.FilePath) : System.FilePath :=
  let parts := p.normalize.components.foldl (fun out c =>
    if c == "." then out
    else if c == ".." then match out.getLast? with
      | some d => if d == ".." || d.isEmpty then out ++ [c] else out.dropLast
      | none => [c]
    else out ++ [c]) []
  if parts.isEmpty then "." else System.mkFilePath parts

/-- The interfaces and the structs that are declared in it. -/
def interfacesOf : List Tok → List (String × Nat)
  | ⟨.at "interface", _⟩ :: ⟨.ident _, _⟩ :: ⟨.sym "(", _⟩ :: ts => interfacesOf ts
  | ⟨.at "interface", _⟩ :: ⟨.ident n, l⟩ :: ts => (n, l) :: interfacesOf ts
  | ⟨.ident "typedef", _⟩ :: ⟨.ident "struct", _⟩ :: ts => match ts.dropWhile (·.kind != .sym "}") with
    | _ :: ⟨.ident n, l⟩ :: _ => (n, l) :: interfacesOf ts
    | _ => interfacesOf ts
  | _ :: ts => interfacesOf ts
  | [] => []

def constantsOf : List Tok → List String
  | ⟨.ident "const", _⟩ :: ts =>
    let here := ts.takeWhile (·.kind != .sym ";")
    (here.zip here.tail).filterMap (fun | (⟨.ident n, _⟩, ⟨.sym "=", _⟩) => some n | _ => none) ++ constantsOf ts
  | _ :: ts => constantsOf ts
  | [] => []

def hasMain : List Tok → Option Nat
  | ⟨.ident "int", l⟩ :: ⟨.ident "main", _⟩ :: _ => some l
  | _ :: ts => hasMain ts
  | [] => none

/-- `(World as PhysicsWorld, …)`, if there is one, and `;` -/
def parseRenames : P (List (String × String)) := do
  let mut out := []
  if ← isSym "(" then
    expect "("
    repeat
      let a ← ident "a name of the package"
      let t ← next
      unless t.kind == .ident "as" do failAt t.line s!"expected `as` and the name to use here, found {t.kind.show}"
      out := out ++ [(a, ← ident "the name to use here")]
      if ← isSym "," then expect "," else break
    expect ")"
  expect ";"
  return out

/-- A file that `#import` names, from file `k`. -/
def importFile (k : Nat) (path : String) (line : Nat) : Load Nat := do
  let f := (← getFiles).files[k]!
  let p := System.FilePath.mk path
  if p.isAbsolute then wrong line "an import is a path from the file it is in, not from the root of the disk"
  unless p.extension == some "wyv" do wrong line s!"`{path}` is not a `.wyv` file"
  let shown := tidy (f.shown.parent.getD "." / p)
  if shown.fileName == some manifest then wrong line s!"`{manifest}` is not a part of the program; `@import` names a package"
  unless ← shown.pathExists do wrong line s!"there is no file `{shown}`"
  if ← shown.isDir then wrong line s!"`{shown}` is a folder"
  -- some systems find it by another spelling, and others do not
  let real ← IO.FS.realPath shown
  let name := shown.fileName.getD ""
  let there := (← (shown.parent.getD ".").readDir).map (·.fileName)
  unless there.contains name do
    wrong line s!"there is no file `{shown}`" ((there.toList.filter (·.toLower == name.toLower)).map (s!"there is one called `{·}`"))
  let package ← packageOf (shown.parent.getD ".") (real.parent.getD "/")
  unless package == f.package do
    let fs ← getFiles
    let whose := match package with | some q => s!"the package `{fs.packages[q]!.name}`" | none => "no package"
    wrong line s!"`{shown}` belongs to {whose}, and `#import` stays in its own" ["`@import` brings in another package"]
  addFile shown real package

/-- A package that `@import` names, from file `k`, with the files that make its face. -/
def importPackage (k : Nat) (name : String) (line : Nat) : Load Nat := do
  let f := (← getFiles).files[k]!
  let some mine := f.package
    | wrong line s!"`@import` needs a `{manifest}` in this folder or one above it, to say where `{name}` is"
  let here := (← getFiles).packages[mine]!
  if name == here.name then wrong line s!"this file is a part of `{name}` itself" ["`#import` brings in a file of the same package"]
  let some { origin, line := at_, .. } := here.needs.find? (·.name == name)
    | wrong line s!"`{here.shown / manifest |> tidy}` does not require `{name}`"
  let fs ← getFiles
  let (shown, fetched) ← match origin with
    | .folder path =>
      if here.fetched.isSome then wrong at_ s!"`{here.name}` was fetched, and cannot name a folder"
      let shown := tidy (if (System.FilePath.mk path).isAbsolute then path else here.shown / path)
      unless ← (shown / manifest).pathExists do wrong at_ s!"there is no package in `{shown}`: it has no `{manifest}`"
      pure (shown, none)
    | .address a v =>
      let ask := "`wyvec fetch` gets what is missing"
      let some l := fs.locked.find? (·.is a v.major) | wrong at_ s!"`{lockName}` does not have `{a}`" [ask]
      unless v.le l.version do wrong at_ s!"`{lockName}` has `{a}` {l.version}, and {v} is required" [ask]
      let some store := fs.store | wrong at_ "there is no place for fetched packages" ["WYVE_PACKAGES can name one"]
      let shown := store / l.folder
      unless ← (shown / manifest).pathExists do wrong at_ s!"`{a}` {l.version} is not on this machine" [ask]
      -- once for each build: nobody has touched it since it was fetched
      unless fs.packages.any (·.shown == shown) do
        unless packageHash (← filesUnder shown) == l.hash do
          wrong at_ s!"`{a}` {l.version} is not what `{lockName}` says it is" [s!"its files are in {shown}"]
      pure (shown, some a)
  let real ← IO.FS.realPath shown
  let q ← openPackage shown real fetched
  let p := (← getFiles).packages[q]!
  unless p.name == name do wrong at_ s!"the package in `{shown}` calls itself `{p.name}`, not `{name}`"
  unless p.opened do
    let names := (← shown.readDir).map (·.fileName) |>.filter fun n => n.endsWith ".wyv" && n != manifest
    let face ← (names.qsort (· < ·)).toList.mapM fun (n : String) => do
      let real ← IO.FS.realPath (shown / n)
      addFile (shown / n) real (some q)
    if face.isEmpty then wrong at_ s!"the package `{name}` has no `.wyv` files in `{shown}`"
    changeFiles fun fs => { fs with packages := fs.packages.modify q ({ · with face, opened := true }) }
  return q

/-- The imports file `k` starts with. -/
partial def importsOf (k : Nat) (toks : List Tok) (sees : List Nat) (packages : List Import) : Load Unit := do
  match toks with
  | ⟨.import path, line⟩ :: toks =>
    let j ← importFile k path line
    if j == k then wrong line "a file cannot import itself"
    if sees.contains j then wrong line s!"`{path}` is imported twice"
    importsOf k toks (sees ++ [j]) packages
  | ⟨.at "import", line⟩ :: toks =>
    let asked : P (String × List (String × String)) := do
      let package ← ident "the name of a package"
      return (package, ← parseRenames)
    let ((package, renamed), toks) ← lift (asked.run toks)
    let to ← importPackage k package line
    if packages.any (·.to == to) then wrong line s!"`{package}` is imported twice"
    importsOf k toks sees (packages ++ [{ package, renamed, line, to }])
  | _ => changeFiles fun fs => { fs with files := fs.files.modify k ({ · with sees, packages, tokens := toks }) }

/-- What file `f` sees: a name, whose it is, and what it stands for. Its own package comes
    first, so that a name new in another package cannot get in the way of one here. -/
def Files.view {α} (fs : Files) (k : Nat) (of : Nat → List (String × α)) : List (String × String × α) :=
  let f := fs.files[k]!
  let shown (j : Nat) := fs.files[j]!.shown.toString
  let own := (k :: f.sees).flatMap fun j => (of j).map fun (n, a) => (n, shown j, a)
  let mine := Std.HashSet.ofList (own.map (·.1))
  own ++ (f.packages.flatMap fun i => fs.packages[i.to]!.face.flatMap fun j => (of j).map fun (n, a) =>
    ((i.renamed.lookup n).getD n, s!"the package `{i.package}`", a)).filter fun (n, _) => !mine.contains n

/-- Read `file` and all it imports, each once. -/
partial def loadAll (file : System.FilePath) : Load Unit := do
  let real ← IO.FS.realPath file
  discard <| addFile file real none
  let store ← storeDir
  changeFiles fun fs => { fs with store }
  let package ← packageOf (tidy (file.parent.getD ".")) (real.parent.getD "/")
  -- only the lock of the package that is compiled counts, not those of others
  if let some p := package then
    let lock := (← getFiles).packages[p]!.shown / lockName
    if !(← getFiles).asked && (← lock.pathExists) then
      match readLock (← IO.FS.readFile lock) with
      | .ok locked => changeFiles fun fs => { fs with locked }
      | .error e => wrong 1 e
  changeFiles fun fs => { fs with files := fs.files.modify 0 ({ · with package }) }
  let mut k := 0
  while k < (← getFiles).files.size do
    let f := (← getFiles).files[k]!
    unless f.shown.fileName == some manifest do
      importsOf k (← lift (lex f.text.toList (k * fileLines + 1) #[])).toList [] []
    k := k + 1
  -- only now is it known which types a file sees
  let fs ← getFiles
  let types := fs.files.map fun f => (interfacesOf f.tokens).map (·.1) ++ (enumsOf f.tokens).map (·.1) ++ (aliasesOf f.tokens).map (·.1)
  for at_ in [0:fs.files.size] do
    let own := (fs.view at_ fun j => types[j]!.map fun n => (n, ())).map (·.1)
    let tokens ← lift (programTokens own fs.files[at_]!.tokens.toArray)
    changeFiles fun fs => { fs with files := fs.files.modify at_ ({ · with tokens := tokens.toList }) }
  -- packages in a circle could not be told apart from one package
  let fs ← getFiles
  let edges := fs.files.toList.flatMap fun f => f.packages.filterMap fun i => f.package.map fun p => (p, i.to, i.line)
  let rec reach (n : Nat) (seen : List Nat) : List Nat := match n with
    | 0 => seen
    | n + 1 => reach n (seen ++ edges.filterMap fun (a, b, _) => if seen.contains a then some b else none).eraseDups
  for (a, b, line) in edges do
    if (reach fs.packages.size [b]).contains a then
      wrong line s!"`{fs.packages[b]!.name}` itself needs `{fs.packages[a]!.name}`: packages cannot import each other"

/-- As `load`, for a file of a fetched package, which goes by the lock of who asked for it. -/
def loadWith (locked : List Locked) (file : System.FilePath) : IO (Files × Option Diag) := do
  let all ← IO.mkRef { locked, asked := true }
  let r ← ((loadAll file).run all).run
  return (← all.get, match r with | .ok _ => none | .error d => some d)

def load (file : System.FilePath) : IO (Files × Option Diag) := do
  let all ← IO.mkRef {}
  let r ← ((loadAll file).run all).run
  return (← all.get, match r with | .ok _ => none | .error d => some d)

/-- What an interface of file `f` is called in the program. -/
def Files.called (fs : Files) (f : Source) (name : String) : String :=
  match f.package with
  | none => name
  | some p => if some p == fs.files[0]!.package || preludeNames.contains name then name else s!"{fs.packages[p]!.unique}${name}"

/-- Does the token between these two name an interface or a struct, going by its place? -/
def namesType (before after : Option TokKind) : Bool :=
  (match before with | some (.sym s) => ["[", "(", ";", "{", "}"].contains s | _ => false) &&
  match after with | some (.ident _) => true | some (.sym s) => s == "*" | _ => false

/-- Which of all the constants each name is in file `k`. -/
def Files.places (fs : Files) (defs : List Constant) (k : Nat) : Std.HashMap String Nat :=
  let inFile (j : Nat) : List (String × Nat) := defs.zipIdx.filterMap fun (d, i) => if d.line / fileLines == j then some (d.name, i) else none
  (fs.view k inFile).foldl (fun h (n, _, i) => h.insertIfNew n i) {}

/-- One module of all the files, with every name of an interface made that of the program. Its constants are as written. -/
def Files.parsed (fs : Files) : Except Diag Module := do
  let mut m : Module := { ifaces := [], impls := [] }
  let files := fs.files.toList.zipIdx
  let defined := fs.files.map fun f => (interfacesOf f.tokens).map fun (n, l) => (n, fs.called f n, l)
  -- the other words for types; what they stand for is what their own file sees by it
  let others := (List.range fs.files.size).toArray.map fun j =>
    let f := fs.files[j]!
    let known := fs.view j fun i => defined[i]!.map fun (n, c, _) => (n, c)
    let words := fs.view j fun i => (aliasesOf fs.files[i]!.tokens).map (fun (n, ts, _) => (n, ts)) ++ (enumsOf fs.files[i]!.tokens).map fun (n, l) => (n, [⟨.ident "int", l⟩])
    let rec all (deep : Nat) (t : Tok) : List Tok := match deep, t.kind with
      | d + 1, .ident n => match words.lookup n with
        | some (_, ts) => ts.flatMap (all d)
        | none => [{ t with kind := .ident (((known.lookup n).map (·.2)).getD n) }]
      | _, _ => [t]
    (aliasesOf f.tokens).map (fun (n, ts, l) => (n, ts.flatMap (all 16), l)) ++ (enumsOf f.tokens).map fun (n, l) => (n, [⟨.ident "int", l⟩], l)
  let everywhere := Std.HashMap.ofList (files.flatMap fun (f, k) => defined[k]!.map fun (n, _, _) => (n, f))
  for (f, k) in files do
    if k > 0 && f.package != fs.files[0]!.package then
      if let some l := hasMain f.tokens then
        throw { msg := "a package with an `int main(void)` in its folder is a program, and cannot be imported", line := l }
    let view := fs.view k fun j => defined[j]!.map fun (n, c, _) => (n, c)
    for i in f.packages do
      for (n, _) in i.renamed do
        unless fs.packages[i.to]!.face.any fun j => defined[j]!.any (·.1 == n) || (constantsOf fs.files[j]!.tokens).contains n do
          throw { msg := s!"`{i.package}` has no `{n}`", line := i.line }
    let find := view.foldl (fun (h : Std.HashMap String (List (String × String))) (n, w, c) =>
      h.insert n (((h[n]?).getD []) ++ [(w, c)])) {}
    let words := Std.HashMap.ofList ((fs.view k fun j => others[j]!.map fun (n, ts, _) => (n, ts)).reverse.map fun (n, _, ts) => (n, ts))
    let all := (fs.view k fun j => others[j]!.map fun (n, _, l) => (n, l)).map (·.1)
    for (n, _, line) in others[k]! do
      if (all.filter (· == n)).length > 1 || (find[n]?).isSome || (typeNames.lookup n).isSome then
        throw { msg := s!"`{n}` is already defined", line }
    let toks := f.tokens.toArray
    let mut out : Array Tok := #[]
    let mut before : Option TokKind := none
    -- in a `typedef` of a name, which is over with its `;`
    let mut naming := false
    for (t, i) in f.tokens.zipIdx do
      let after := (toks[i + 1]?).map (·.kind)
      let mut t' := t
      let next := (toks[i + 1]?).bind fun u => match u.kind with | .ident n => some n | _ => none
      if t.kind == .ident "typedef" && next.any (!["struct", "enum"].contains ·) then naming := true
      if t.kind == .sym ";" then naming := false
      if naming then out := out.push t; before := some t.kind; continue
      if let .ident n := t.kind then
        -- a label and a field are no interface, whatever they are called
        unless before == some (.sym ".") || (after == some (.sym ":") && before != some (.at "interface")) do
          match (find[n]?).getD [] with
          | (w, c) :: more =>
            if let some (w', _) := more.find? (·.2 != c) then
              throw { msg := s!"`{n}` is both in {w} and in {w'}", line := t.line, notes := ["`@import Package (Name as OtherName);` gives one of them another name in this file"] }
            t' := { t with kind := .ident c }
          | [] =>
            if namesType before after then
              if let some g := everywhere[n]? then
                let whose := if g.package == f.package then s!"declared in {g.shown}" else match g.package with
                  | some p => s!"in the package `{fs.packages[p]!.name}`" | none => s!"declared in {g.shown}"
                throw { msg := s!"`{n}` is {whose}, which this file does not import", line := t.line }
      let isLabel := after == some (.sym ":") && before != some (.sym "[") && before != some (.sym "(")
      match t'.kind with
      | .ident n => match words[n]? with
        | some ts => if before == some (.sym ".") || isLabel then out := out.push t' else out := out ++ (ts.map ({ · with line := t.line })).toArray
        | none => out := out.push t'
      | _ => out := out.push t'
      before := some t.kind
    m := (← (parseModule m).run out.toList).1
  return m

/-- The same, with its constants worked out. -/
def Files.join (fs : Files) : Except Diag Module := do
  let m ← fs.parsed
  let files := fs.files.toList.zipIdx
  -- constants have no place in the program but where they are used
  let seen := (files.map fun (_, k) => fs.places m.defs k).toArray
  let values ← (Constants.mk m.defs.toArray fun f x => seen[f]?.bind (·[x]?)).literals
  let consts := values.zip (m.defs.map (·.line / fileLines))
  let mut views : List (List (String × SExpr)) := []
  for (f, k) in files do
    let view := fs.view k fun j => consts.filterMap fun ((n, e), i) => if i == j then some (n, e, j) else none
    for (n, w, _, j) in view do
      if let some (_, w', _, _) := view.find? fun (n', _, _, j') => n' == n && j' != j then
        if let some t := f.tokens.find? (·.kind == .ident n) then
          throw { msg := s!"`{n}` is both in {w} and in {w'}", line := t.line, notes := ["`@import Package (NAME as OTHER);` gives one of them another name in this file"] }
    views := views ++ [view.map fun (n, _, e, _) => (n, e)]
  return { m with consts := values, constsIn := consts.map (·.2), constsOf := views }

/-- Put the names of the files into a text with places, and names as the files have them. -/
def Files.fill (fs : Files) (text : String) : String :=
  -- a fetched file goes by its address
  let text := match fs.store with | some d => text.replace s!"{d}/" "" | none => text
  let text := fs.packages.foldl (fun t p => t.replace s!"{p.unique}$" "") (text.replace addedToStrings "String")
  match text.splitOn "⟦" with
  | [] => ""
  | a :: rest => a ++ String.join (rest.map fun s => match s.splitOn "⟧" with
    | p :: more => (match p.splitOn ":" with
        | [k, l] => match k.toNat?.bind (fs.files[·]?) with | some f => s!"{l} of {f.shown}" | none => p
        | _ => p) ++ "⟧".intercalate more
    | [] => "")

def Diag.renderIn (d : Diag) (fs : Files) (file : String) (clang : Bool := false) : String :=
  let shown := match fs.files[d.line / fileLines]? with | some f => f.shown.toString | none => file
  let render := if clang then Diag.renderClang else Diag.render
  fs.fill (render { d with line := d.line % fileLines, msg := asWritten d.msg, notes := d.notes.map asWritten } (if d.line < fileLines then file else shown))

end Wyve
