import Wyve.Parse
/-
  What is written down about packages: `Package.wyv`, `Package.lock`, versions, and the
  hash of a package's files.
-/
namespace Wyve

/-! ## SHA-256 -/

namespace Sha256

def k : Array UInt32 := #[
  0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
  0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
  0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
  0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
  0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
  0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
  0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
  0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2]

def start : Array UInt32 := #[
  0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19]

def rotr (x n : UInt32) : UInt32 := (x >>> n) ||| (x <<< (32 - n))

def pad (m : ByteArray) : ByteArray := Id.run do
  let mut out := m.push 0x80
  while out.size % 64 != 56 do out := out.push 0
  let bits := m.size * 8
  for i in [0:8] do out := out.push (bits >>> (8 * (7 - i))).toUInt8
  return out

def block (h : Array UInt32) (m : ByteArray) (at_ : Nat) : Array UInt32 := Id.run do
  let mut w : Array UInt32 := Array.mkEmpty 64
  for i in [0:16] do
    let b (j : Nat) := (m.get! (at_ + 4 * i + j)).toUInt32
    w := w.push ((b 0 <<< 24) ||| (b 1 <<< 16) ||| (b 2 <<< 8) ||| b 3)
  for i in [16:64] do
    let x := w[i - 15]!
    let y := w[i - 2]!
    w := w.push (w[i - 16]! + (rotr x 7 ^^^ rotr x 18 ^^^ (x >>> 3)) + w[i - 7]! + (rotr y 17 ^^^ rotr y 19 ^^^ (y >>> 10)))
  let mut (a, b, c, d) := (h[0]!, h[1]!, h[2]!, h[3]!)
  let mut (e, f, g, z) := (h[4]!, h[5]!, h[6]!, h[7]!)
  for i in [0:64] do
    let t1 := z + (rotr e 6 ^^^ rotr e 11 ^^^ rotr e 25) + ((e &&& f) ^^^ ((~~~e) &&& g)) + k[i]! + w[i]!
    let t2 := (rotr a 2 ^^^ rotr a 13 ^^^ rotr a 22) + ((a &&& b) ^^^ (a &&& c) ^^^ (b &&& c))
    (z, g, f, e, d, c, b, a) := (g, f, e, d + t1, c, b, a, t1 + t2)
  return #[h[0]! + a, h[1]! + b, h[2]! + c, h[3]! + d, h[4]! + e, h[5]! + f, h[6]! + g, h[7]! + z]

def hex (m : ByteArray) : String := Id.run do
  let p := pad m
  let mut h := start
  for i in [0:p.size / 64] do h := block h p (64 * i)
  return String.join (h.toList.map fun x => String.ofList ((List.range 8).map fun i =>
    ((x >>> (28 - 4 * i).toUInt32) &&& 15).toNat.digitChar))

end Sha256

/-- The hash of a package: of the hashes and paths of its files, in order of the paths. -/
def packageHash (files : List (String × String)) : String :=
  let sorted := (files.toArray.qsort fun a b => a.1 < b.1).toList
  Sha256.hex (String.join (sorted.map fun (p, t) => s!"{Sha256.hex t.toUTF8}  {p}\n")).toUTF8

/-! ## Versions and addresses -/

structure Version where
  (major minor patch : Nat)
  deriving DecidableEq, Repr, Inhabited

instance : ToString Version := ⟨fun v => s!"{v.major}.{v.minor}.{v.patch}"⟩

def Version.le (a b : Version) : Bool :=
  a.major < b.major || (a.major == b.major && (a.minor < b.minor || (a.minor == b.minor && a.patch ≤ b.patch)))

/-- `1.4.0`, and no other way to write it. -/
def Version.read (s : String) : Option Version :=
  match s.splitOn "." with
  | [a, b, c] => do
    let v : Version := ⟨← a.toNat?, ← b.toNat?, ← c.toNat?⟩
    if toString v == s then some v else none
  | _ => none

/-- A host and a path, `github.com/someone/physics`. It becomes a part of file names and of
    a command, so what may be in it is little. -/
def addressOk (s : String) : Bool :=
  let parts := s.splitOn "/"
  s.length ≤ 200 && parts.length ≥ 2 && parts.all (fun p => !p.isEmpty && !p.startsWith "." && !p.startsWith "-" && !p.endsWith "." &&
    p.all fun c => (c.isAlphanum && c.toNat < 128) || c == '-' || c == '_' || c == '.') &&
  (parts.head!.splitOn ".").length ≥ 2

/-! ## `Package.wyv` -/

def manifest : String := "Package.wyv"

/-- Where a required package is. -/
inductive Origin
  | folder (path : String)
  /-- at least this version of what is at the address -/
  | address (at_ : String) (version : Version)
  deriving DecidableEq, Repr, Inhabited

structure Need where
  name : String
  origin : Origin
  line : Nat
  deriving Inhabited, Repr

structure Manifest where
  name : String
  /-- the address it says it has -/
  address : Option String := none
  needs : List Need := []
  /-- the line of `@end` -/
  last : Nat := 0
  deriving Inhabited, Repr

def readText (what : String) : P String := do
  let t ← next
  let .string bytes := t.kind | failAt t.line s!"{what}, `@\"…\"`"
  let some s := String.fromUTF8? (ByteArray.mk (bytes.map fun b => b.toNat.toUInt8).toArray) | failAt t.line "this is not text"
  return s

def readAddress : P String := do
  let line := (← peek).line
  let s ← readText "`from:` needs an address"
  unless addressOk s do failAt line s!"`{s}` is not an address like `github.com/someone/physics`"
  return s

/-- `@package Game from:@"…"`, then the packages it requires, and `@end` -/
partial def parseManifest : P Manifest := do
  let t ← next
  unless t.kind == .at "package" do failAt t.line s!"`{manifest}` starts with `@package` and a name"
  let mut m : Manifest := { name := ← ident "the package's name" }
  if (← peek).kind == .ident "from" then
    discard next; expect ":"
    m := { m with address := some (← readAddress) }
  repeat
    let t ← next
    match t.kind with
    | .at "requires" =>
      let n ← ident "the name of a package"
      let how ← peek
      let origin ← match how.kind with
        | .ident "at" => do
          discard next; expect ":"
          pure (Origin.folder (← readText "`at:` needs a folder"))
        | .string _ => do
          -- `versionsAsText` made it one
          let some v := Version.read (← readText "a version") | failAt t.line "a version is three numbers, `1.4.0`"
          let f ← next
          unless f.kind == .ident "from" do failAt f.line "expected `from:` and an address after the version"
          expect ":"
          pure (Origin.address (← readAddress) v)
        | _ => failAt how.line "expected `at:` and a folder, or a version like `1.4.0` and `from:`"
      if m.needs.any (·.name == n) then failAt t.line s!"`{n}` is required twice"
      m := { m with needs := m.needs ++ [⟨n, origin, t.line⟩] }
    | .at "end" => m := { m with last := t.line }; break
    | k => failAt t.line s!"expected `@requires` or `@end`, found {k.show}"
  let t ← next
  unless t.kind == .eof do failAt t.line s!"expected the end of the file, found {t.kind.show}"
  return m

/-- `1.10.0` would be read as numbers, and 1.10 is not 1.1: put quotes around it. -/
def versionsAsText (text : String) : String :=
  "\n".intercalate <| (text.splitOn "\n").map fun l =>
    if !l.trimAsciiStart.toString.startsWith "@requires" then l else
    " ".intercalate <| (l.splitOn " ").map fun w =>
      if (w.splitOn ".").length == 3 && w.all (fun c => c.isDigit || c == '.') then s!"@\"{w}\"" else w

def readManifest (text : String) (line : Nat) : Except Diag Manifest := do
  return (← parseManifest.run (← tokensOf (versionsAsText text) line).toList).1

/-! ## `Package.lock` -/

def lockName : String := "Package.lock"

/-- Which version was taken, and the hash of its files. -/
structure Locked where
  address : String
  version : Version
  hash : String
  deriving DecidableEq, Repr, Inhabited

/-- Versions that begin with another number are other packages, as they need not fit. -/
def Locked.is (l : Locked) (address : String) (major : Nat) : Bool := l.address == address && l.version.major == major

def writeLock (ls : List Locked) : String :=
  "// Made by `wyvec add` and `wyvec fetch`. Keep it with the source.\n" ++
  String.join (((ls.map fun l => s!"{l.address} {l.version} sha256:{l.hash}\n").toArray.qsort (· < ·)).toList)

def readLock (text : String) : Except String (List Locked) :=
  ((text.splitOn "\n").zipIdx.filter fun (l, _) => !l.trimAscii.isEmpty && !l.startsWith "//").mapM fun (l, i) =>
    let no := Except.error s!"line {i + 1} of {lockName} is not one that wyvec wrote; `wyvec fetch` makes it anew if you delete it"
    match l.splitOn " " with
    | [a, v, h] => match Version.read v with
      | some v => if addressOk a && h.startsWith "sha256:" && h.length == 71 && (h.drop 7).all (fun c => c.isDigit || ('a' ≤ c && c ≤ 'f'))
          then .ok ⟨a, v, (h.drop 7).toString⟩ else no
      | none => no
    | _ => no

end Wyve
