import Wyve.Load
import Wyve.EmitFn
/-
  `wyvec add` and `wyvec fetch`: the only two commands that use the network.

  Git is asked for the files of a tagged commit, and nothing of the package is run. There is
  no checkout: the contents are read out of an empty repository without hooks, and only of
  `.wyv` files.
-/
namespace Wyve

/-- What is known about the packages so far. -/
structure Shelf where
  dir : System.FilePath
  /-- as `Package.lock` was, whose hashes have to stay true -/
  locked : List Locked
  got : IO.Ref (List Locked)

def fail {α} (msg : String) : IO α := throw (.userError msg)

def git (args : Array String) (cwd : Option System.FilePath := none) : IO String := do
  let r ← IO.Process.output {
    cmd := "git", cwd
    args := #["-c", "core.hooksPath=/dev/null", "-c", "protocol.ext.allow=never"] ++ args
    -- to ask for a password there would be nobody
    -- and what a surrounding git says of its own repository is not about this one
    env := #[("GIT_TERMINAL_PROMPT", some "0"), ("LC_ALL", some "C"), ("GIT_DIR", none), ("GIT_WORK_TREE", none),
             ("GIT_INDEX_FILE", none), ("GIT_OBJECT_DIRECTORY", none)] }
  if r.exitCode != 0 then
    fail s!"git {args[0]!} failed:\n{r.stderr.trimAscii}"
  return r.stdout

def urlOf (address : String) : String := s!"https://{address}"

/-- The versions a package has: its tags like `v1.4.0`. -/
def versionsOf (address : String) : IO (List Version) := do
  let out ← git #["ls-remote", "--tags", "--refs", "--", urlOf address]
  return (out.splitOn "\n").filterMap fun l => match l.splitOn "\trefs/tags/v" with
    | [_, v] => Version.read v
    | _ => none

/-- May a file of a package be called this? Its path becomes one on this machine. -/
def pathOk (p : String) : Bool :=
  let parts := p.splitOn "/"
  p.length ≤ 300 && parts.length ≤ 20 && parts.all fun s => !s.isEmpty && !s.startsWith "." && !s.startsWith "-" &&
    s.all fun c => c.toNat ≥ 32 && c != '\\' && c != ':' && c.toNat != 127

/-- The `.wyv` files of a version, read from its tag. -/
def download (address : String) (v : Version) : IO (List (String × String)) :=
  IO.FS.withTempDir fun dir => do
    discard <| git #["init", "--quiet", "--bare", "--template=", "."] dir
    let tag := s!"refs/tags/v{v}"
    discard <| git #["fetch", "--quiet", "--depth=1", "--no-tags", "--no-recurse-submodules", "--", urlOf address, s!"{tag}:{tag}"] dir
    let tree ← git #["ls-tree", "-r", "-l", "-z", "--full-tree", tag ++ "^{commit}"] dir
    let mut wanted : List (String × String) := []
    let mut size := 0
    for e in tree.splitOn "\x00" do
      -- mode, kind, object, size, a tab and the path
      match e.splitOn "\t" with
      | info :: path =>
        let path := "\t".intercalate path
        let [mode, "blob", object, n] := (info.splitOn " ").filter (!·.isEmpty) | continue
        unless path.endsWith ".wyv" do continue
        -- a link would lead who knows where
        unless mode == "100644" || mode == "100755" do fail s!"`{path}` in {address} v{v} is not an ordinary file"
        unless pathOk path do fail s!"{address} v{v} has a file with a name that is not allowed: {path.quote}"
        size := size + n.toNat?.getD 0
        wanted := wanted ++ [(path, object)]
      | [] => continue
    if wanted.length > 5000 || size > 50000000 then fail s!"{address} v{v} is too large for a package"
    let lower := wanted.map (·.1.toLower)
    if lower.eraseDups.length != lower.length then
      fail s!"{address} v{v} has files whose names differ only in upper and lower case"
    unless wanted.any (·.1 == manifest) do fail s!"{address} v{v} is not a package: it has no `{manifest}`"
    wanted.mapM fun (path, object) => do
      try return (path, ← git #["cat-file", "blob", object] dir)
      catch e => fail s!"`{path}` in {address} v{v} cannot be read: {e}"

/-- The package at an address, from this machine or from its tag, held to its hash if that is
    known. What it requires is not looked at. -/
def obtain (s : Shelf) (address : String) (v : Version) : IO Manifest := do
  let known := (s.locked ++ (← s.got.get)).find? fun l => l.address == address && l.version == v
  let l : Locked := known.getD { address, version := v, hash := "" }
  let folder := s.dir / l.folder
  let here ← (folder / manifest).pathExists
  let files ← if here then filesUnder folder else do
    IO.eprintln s!"fetching {address} {v}"
    download address v
  let hash := packageHash files
  if let some k := known then
    if k.hash != hash then
      fail <| s!"{address} {v} is not what it was: its files have another hash than `{lockName}` says\n" ++
        (if here then s!"somebody changed them in {folder}; delete that folder to fetch it again"
         else "the tag was moved, or something in between is not what it seems; nothing was changed here")
  let some text := files.lookup manifest | fail s!"{address} {v} is not a package: it has no `{manifest}`"
  let m ← match readManifest text 1 with
    | .ok m => pure m
    | .error d => fail (d.render s!"{address}@{v}/{manifest}")
  if let some a := m.address then
    unless a == address do fail s!"the package at {address} says that it is {a}"
  for n in m.needs do
    if let .folder p := n.origin then fail s!"{address} {v} requires a folder, `{p}`, which only its author has"
  unless here do
    -- whole or not at all
    let up := folder.parent.getD "."
    IO.FS.createDirAll up
    let new := up / s!".{← IO.Process.getPID}.new"
    if ← new.pathExists then IO.FS.removeDirAll new
    for (p, t) in files do
      let to := new / System.mkFilePath (p.splitOn "/")
      IO.FS.createDirAll (to.parent.getD new)
      IO.FS.writeFile to t
    try IO.FS.rename new folder
    catch e =>
      -- another `wyvec` was faster
      IO.FS.removeDirAll new
      unless ← (folder / manifest).pathExists do throw e
  s.got.modify fun g => if g.any fun k => k.address == address && k.version == v then g else g ++ [{ l with hash }]
  return m

/-- All that the package in `root` requires, as Go does it: of each package the highest of the
    versions that anyone asks for, and never a higher one, so that the answer is always the
    same. Packages in folders are read where they are. -/
partial def resolve (s : Shelf) (root : System.FilePath) (m : Manifest) : IO (List Locked) := do
  let chosen ← IO.mkRef ([] : List (String × Version))
  let seen ← IO.mkRef ([] : List String)
  let rec visit (dir : Option System.FilePath) (m : Manifest) : IO Unit := do
    for n in m.needs do
      match n.origin, dir with
      | .folder p, some dir =>
        let to := if (System.FilePath.mk p).isAbsolute then System.FilePath.mk p else dir / p
        unless ← (to / manifest).pathExists do fail s!"there is no package in `{tidy to}`, which `{m.name}` requires"
        let real := (← IO.FS.realPath to).toString
        if (← seen.get).contains real then continue
        seen.modify (real :: ·)
        match readManifest (← IO.FS.readFile (to / manifest)) 1 with
        | .ok m => visit (some to) m
        | .error d => fail (d.render (tidy (to / manifest)).toString)
      | .folder p, none => fail s!"`{m.name}` requires a folder, `{p}`, which only its author has"
      | .address a v, _ =>
        chosen.modify fun c => match c.find? fun (a', v') => a' == a && v'.major == v.major with
          | some (_, v') => if v.le v' then c else c.map fun e => if e == (a, v') then (a, v) else e
          | none => c ++ [(a, v)]
        let key := s!"{a}@{v}"
        if (← seen.get).contains key then continue
        seen.modify (key :: ·)
        visit none (← obtain s a v)
  visit (some root) m
  let got ← s.got.get
  return (← chosen.get).filterMap fun (a, v) => got.find? fun l => l.address == a && l.version == v

/-- The folder of the package that this folder is in. -/
partial def ownPackage (dir : System.FilePath) : IO System.FilePath := do
  if ← (dir / manifest).pathExists then return dir
  match dir.parent with
  | some up => if up == dir || up.toString.isEmpty then fail s!"there is no `{manifest}` in this folder or one above it" else ownPackage up
  | none => fail s!"there is no `{manifest}` in this folder or one above it"

def openShelf (root : System.FilePath) : IO Shelf := do
  let some dir ← storeDir | fail "there is no place for fetched packages; WYVE_PACKAGES can name one"
  let file := root / lockName
  let locked ← if ← file.pathExists then
      match readLock (← IO.FS.readFile file) with | .ok l => pure l | .error e => fail e
    else pure []
  return { dir, locked, got := ← IO.mkRef [] }

def ownManifest (root : System.FilePath) : IO (String × Manifest) := do
  let text ← IO.FS.readFile (root / manifest)
  match readManifest text 1 with
  | .ok m => return (text, m)
  | .error d => fail (d.render (root / manifest).toString)

/-- Replace a file whole. -/
def replaceFile (file : System.FilePath) (text : String) : IO Unit := do
  let new := file.addExtension "new"
  IO.FS.writeFile new text
  IO.FS.rename new file

/-- What a program can do outside its own memory, in words, from what it can ask for. -/
def abilities (ops : List Sys) : List String :=
  let any (l : List Sys) (s : String) := if ops.any l.contains then [s] else []
  any [.print] "print" ++ any [.openToRead] "read files" ++ any [.create, .openToAppend] "write files" ++
  any [.input] "read standard input" ++ any [.argumentCount, .argumentLength, .argument] "see the program's arguments"

/-- What a package can do to the world, by what its face reaches; and what it asks of callers.
    An error if it does not compile. -/
def powers (files : List Locked) (store : System.FilePath) (l : Locked) : IO (List String × Nat) := do
  let dir := store / l.folder
  let mut ops : List Sys := []
  let mut asks := 0
  let mut any := false
  for e in (← dir.readDir).qsort (·.fileName < ·.fileName) do
    unless e.fileName.endsWith ".wyv" && e.fileName != manifest do continue
    any := true
    let (fs, bad) ← loadWith files e.path
    let r : E VerifiedProg := match bad with | some d => .error [d] | none => (fs.join.mapError ([·])).bind elabModule
    match r with
    | .error ds => fail (String.join (ds.map (·.renderIn fs e.path.toString)))
    | .ok p =>
      ops := ops ++ p.1.filterMap fun d => match d.2 with | .sys op => some op | _ => none
      let own := p.1.filter fun d => !d.1.contains '$' && !preludeNames.contains d.2.iface
      asks := asks + (own.map fun d => (d.2.params.filter (·.noalias)).length).sum
  unless any do fail s!"{l.address} {l.version} has no `.wyv` files in its folder, so there is nothing to import"
  return (abilities ops, asks)

def describe (p : List String × Nat) : String :=
  (if !p.1.isEmpty then s!"it can {", ".intercalate p.1}, and do nothing else outside its own memory" else "it only computes: it cannot print, or touch files or the network") ++
  (if p.2 > 0 then s!"\n  callers promise {p.2} times that arrays do not overlap (`restrict`)" else "")

/-- `wyvec fetch`: get all that is required, and write down what it was. -/
def fetch (root : System.FilePath) : IO Unit := do
  let s ← openShelf root
  let (_, m) ← ownManifest root
  let all ← resolve s root m
  for l in all do discard <| powers all s.dir l
  if all.isEmpty then IO.println "nothing to fetch"; return
  replaceFile (root / lockName) (writeLock all)
  for l in all do IO.println s!"{l.address} {l.version}"

/-- `wyvec add <address> [version]`: require a package, in its latest version if none is named.
    `Package.wyv` and `Package.lock` change only when all has gone well. -/
def add (root : System.FilePath) (address : String) (version : Option String) : IO Unit := do
  let drop (s p : String) := if s.startsWith p then (s.drop p.length).toString else s
  let trim (s p : String) := if s.endsWith p then (s.dropEnd p.length).toString else s
  let address := trim (trim (drop address "https://") "/") ".git"
  unless addressOk address do fail s!"`{address}` is not an address like github.com/someone/physics"
  let s ← openShelf root
  let (text, m) ← ownManifest root
  let v ← match version with
    | some t => match Version.read (drop t "v") with
      | some v => pure v
      | none => fail s!"`{t}` is not a version like 1.4.0"
    | none =>
      let all ← versionsOf address
      match all with
      | [] => fail s!"{address} has no version: that is a tag like `v1.0.0`"
      | v :: vs => pure (vs.foldl (fun a b => if a.le b then b else a) v)
  let p ← obtain s address v
  let before := m.needs.find? (·.name == p.name)
  let line := s!"@requires {p.name} {v} from:@\"{address}\""
  let lines := text.splitOn "\n"
  let text ← match before with
    | none => pure ("\n".intercalate (lines.take (m.last - 1) ++ [line] ++ lines.drop (m.last - 1)))
    | some n => match n.origin with
      | .address a _ =>
        unless a == address do fail s!"`{manifest}` already has another `{p.name}`, from {a}"
        pure ("\n".intercalate (lines.set (n.line - 1) line))
      | .folder f => fail s!"`{manifest}` already has a `{p.name}`, in the folder {f}"
  let new ← match readManifest text 1 with
    | .ok m => pure m
    | .error d => fail (d.render (root / manifest).toString)
  let all ← resolve s root new
  let some l := all.find? (·.is address v.major) | fail "the package got lost (a bug in wyvec)"
  let now ← powers all s.dir l
  for o in all do if o != l then discard <| powers all s.dir o
  -- does the new version do more than the one before?
  let old := s.locked.find? fun o => o.is address v.major && o.version != l.version
  let was ← match old with
    | some o => try pure (some (← powers s.locked s.dir o)) catch _ => pure none
    | none => pure none
  replaceFile (root / lockName) (writeLock all)
  replaceFile (root / manifest) text
  IO.println s!"{p.name} {l.version} from {address}\n  {describe now}"
  if let some w := was then
    for a in now.1 do
      unless w.1.contains a do IO.println s!"  NEW: {old.get!.version} could not {a}"
  for o in all do
    unless o == l || s.locked.contains o do IO.println s!"  with {o.address} {o.version}"
  IO.println s!"  use it with `@import {p.name};`"

end Wyve
