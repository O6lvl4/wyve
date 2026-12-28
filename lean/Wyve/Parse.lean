import Wyve.Team
import Wyve.Fn
/-
  Lexer and parser for the `.wyv` surface syntax. Trusted, like every
  front end; anything outside the implemented subset is refused by name
  rather than skipped.
-/
namespace Wyve

structure Diag where
  code : Option String := none
  msg : String
  line : Nat
  notes : List String := []
  /-- Valid Wyve that this core does not implement, as opposed to wrong Wyve. -/
  unsupported : Bool := false
  deriving Inhabited, Repr

def Diag.render (d : Diag) (file : String) : String :=
  let kind := if d.unsupported then "unsupported"
    else match d.code with | some c => s!"error[{c}]" | none => "error"
  s!"{kind}: {d.msg}\n  --> {file}:{d.line}\n" ++ String.join (d.notes.map (s!"note: {·}\n"))

/-- In the way clang does, which Xcode and other editors know how to read. -/
def Diag.renderClang (d : Diag) (file : String) : String :=
  let at_ (kind text : String) := s!"{file}:{d.line}: {kind}: {text}\n"
  at_ "error" ((if d.unsupported then "unsupported: " else "") ++ d.msg ++ (d.code.map (s!" [{·}]")).getD "") ++
  String.join (d.notes.map (at_ "note" ·))

/-- Lines of the first file are numbered from 1, those of the next from here on, and so on. -/
def fileLines : Nat := 2 ^ 32

/-- "line 7", with a mark for `places` if that is in another file than the first. -/
def lineText (line : Nat) : String :=
  if line < fileLines then s!"line {line}" else s!"line ⟦{line / fileLines}:{line % fileLines}⟧"

inductive TokKind
  | at (name : String)
  | ident (name : String)
  | int (n : Nat)
  | float (bits : UInt32)
  | double (bits : UInt64)
  | string (bytes : List (BitVec 8))
  /-- `#import "path"` -/
  | «import» (path : String)
  | sym (s : String)
  | eof
  deriving DecidableEq, Repr

structure Tok where
  kind : TokKind
  line : Nat
  deriving Repr

def isIdentStart (c : Char) : Bool := c.isAlpha || c == '_'
def isIdentChar (c : Char) : Bool := c.isAlphanum || c == '_'

def symbols2 : List String := ["++", "--", "-=", "+=", "*=", "/=", "%=", "&=", "|=", "^=", "<=", ">=", "==", "!=", "<<", ">>", "&&", "||"]
def symbols1 : List Char := "+-*/%<>=(){}[];,:&|^!~.?".toList

def digitsVal (ds : List Char) : Nat := ds.foldl (fun n c => n * 10 + (c.toNat - '0'.toNat)) 0

/-- The bits of the number nearest to `mant` times 10 to the `e10`, the even one of two as near:
    `places` after the point, and 2 to the `lowest` for the smallest that has all of them.
    Worked out in whole numbers. `Float.ofScientific` rounds twice when the result is tiny. -/
def nearestBits (mant : Nat) (e10 : Int) (places : Nat) (lowest : Int) : Nat :=
  if mant == 0 then 0 else
  let p := mant * 10 ^ e10.toNat
  let q := 10 ^ (-e10).toNat
  let guess : Int := (p.log2 : Int) - q.log2
  let reaches := q <<< guess.toNat ≤ p <<< (-guess).toNat
  let power := max (if reaches then guess else guess - 1) lowest
  let unit := power - places
  let n := p <<< (-unit).toNat
  let d := q <<< unit.toNat
  let k := n / d
  let twice := 2 * (n % d)
  let k := if twice > d || (twice == d && k % 2 == 1) then k + 1 else k
  k + ((power - lowest).toNat <<< places)

/-- `nearestBits` of the digits `ds`, times 10 to the `e`. Past these ends all numbers are too
    large or 0, and 10 to the power of what somebody typed may not fit in memory. -/
def literalBits (ds : List Char) (e : Int) (places : Nat) (lowest : Int) : Nat :=
  if e < -(ds.length + 400 : Int) then 0 else nearestBits (digitsVal ds) (min e 400) places lowest

/-- What may follow a backslash. -/
def escapes : List (Char × Nat) :=
  [('n', 10), ('t', 9), ('r', 13), ('0', 0), ('\\', 92), ('\'', 39), ('"', 34)]

partial def lex (cs : List Char) (line : Nat) (acc : Array Tok) : Except Diag (Array Tok) :=
  let push k rest :=
    -- what it was called before the language's own names all began with `WYV`
    if k == .ident "usize" then .error { msg := "write `WYVUInt64` for `usize`", line } else lex rest line (acc.push ⟨k, line⟩)
  match cs with
  | [] => .ok (acc.push ⟨.eof, line⟩)
  | '\n' :: r => lex r (line + 1) acc
  | '/' :: '/' :: r => lex (r.dropWhile (· != '\n')) line acc
  | '/' :: '*' :: r =>
    let rec skip (cs : List Char) (line : Nat) : Except Diag (List Char × Nat) :=
      match cs with
      | '*' :: '/' :: r => .ok (r, line)
      | '\n' :: r => skip r (line + 1)
      | _ :: r => skip r line
      | [] => .error { msg := "this comment does not end", line }
    match skip r line with
    | .error e => .error e
    | .ok (r, line) => lex r line acc
  | '#' :: r =>
    let (word, r) := r.span isIdentChar
    if word != "import".toList then .error { msg := s!"unknown directive `#{String.ofList word}`; there is only `#import \"file.wyv\"`", line } else
    match r.dropWhile (· == ' ') with
    | '"' :: r =>
      let (path, r) := r.span fun c => c != '"' && c != '\n'
      if r.head? != some '"' || path.isEmpty then .error { msg := "`#import` needs a file: `#import \"file.wyv\"`", line }
      else push (.import (String.ofList path)) (r.drop 1)
    | _ => .error { msg := "`#import` needs a file: `#import \"file.wyv\"`", line }
  | '@' :: '"' :: r =>
    -- the text, as UTF-8
    let rec text (cs : List Char) (acc : List Char) : Except Diag (List Char × List Char) :=
      match cs with
      | '"' :: r => .ok (acc.reverse, r)
      | '\\' :: c :: r => match escapes.lookup c with
        | some n => text r (Char.ofNat n :: acc)
        | none => .error { msg := s!"unknown escape `\\{c}`", line }
      | '\n' :: _ | [] => .error { msg := "this string does not end on its line", line }
      | c :: r => text r (c :: acc)
    match text r [] with
    | .error e => .error e
    | .ok (t, r) => push (.string ((String.ofList t).toUTF8.toList.map fun b => BitVec.ofNat 8 b.toNat)) r
  | '\'' :: '\\' :: c :: '\'' :: r =>
    match escapes.lookup c with
    | some n => push (.int n) r
    | none => .error { msg := s!"unknown escape `\\{c}`", line }
  | '\'' :: c :: '\'' :: r =>
    if c.toNat < 128 && c != '\'' && c != '\n' then push (.int c.toNat) r
    else .error { msg := "a character literal is one ASCII character", line }
  | '@' :: '[' :: r => push (.sym "@[") r
  | '@' :: '{' :: r => push (.sym "@{") r
  | '@' :: r =>
    let (n, r') := r.span isIdentChar
    if n.isEmpty then .error { msg := "expected directive name after `@`", line }
    else if n.all Char.isDigit || n == "YES".toList || n == "NO".toList then
      .error { msg := s!"numbers are not objects here: write `{String.ofList n}` without the `@`", line }
    else push (.at (String.ofList n)) r'
  | c :: r =>
    if c == ' ' || c == '\t' || c == '\r' then lex r line acc
    else if isIdentStart c then
      let (n, r') := cs.span isIdentChar
      push (.ident (String.ofList n)) r'
    else if c == '0' && (r.head? == some 'x' || r.head? == some 'X') then
      let (ds, r') := (r.drop 1).span isIdentChar
      let digit (c : Char) : Option Nat :=
        if c.isDigit then some (c.toNat - '0'.toNat)
        else if 'a' ≤ c && c ≤ 'f' then some (c.toNat - 'a'.toNat + 10)
        else if 'A' ≤ c && c ≤ 'F' then some (c.toNat - 'A'.toNat + 10) else none
      match ds.foldlM (fun n c => (digit c).map (n * 16 + ·)) 0 with
      | some n =>
        if ds.isEmpty then .error { msg := "malformed number", line }
        else if n < 2 ^ 64 then push (.int n) r'
        else .error { msg := "hexadecimal literal does not fit a 64-bit value", line }
      | none => .error { msg := "malformed number", line }
    else if c.isDigit then
      let (whole, r1) := cs.span Char.isDigit
      let (frac, r2, dot) := match r1 with
        | '.' :: r1 => let (f, r) := r1.span Char.isDigit; (f, r, true)
        | _ => ([], r1, false)
      let expo : Except Diag (Int × List Char × Bool) := match r2 with
        | e :: r2 =>
          if e == 'e' || e == 'E' then
            let (sgn, r3) : Int × List Char := match r2 with
              | '-' :: r => (-1, r)
              | '+' :: r => (1, r)
              | r => (1, r)
            let (ds, r4) := r3.span Char.isDigit
            if ds.isEmpty then .error { msg := "expected digits in exponent", line }
            else .ok (sgn * digitsVal ds, r4, true)
          else .ok (0, e :: r2, false)
        | [] => .ok (0, [], false)
      match expo with
      | .error e => .error e
      | .ok (ex, r3, hasExp) =>
        match r3 with
        | 'f' :: r4 =>
          if (r4.head?.map isIdentChar).getD false then
            .error { msg := "malformed number", line }
          else
            let v := literalBits (whole ++ frac) (ex - frac.length) 23 (-126)
            if v < 255 <<< 23 then push (.float v.toUInt32) r4
            else .error { msg := "float literal does not fit a 32-bit float", line }
        | _ =>
          if (r3.head?.map isIdentChar).getD false then
            .error { msg := "malformed number", line }
          else if dot || hasExp then
            let v := literalBits (whole ++ frac) (ex - frac.length) 52 (-1022)
            if v < 2047 <<< 52 then push (.double v.toUInt64) r3
            else .error { msg := "literal does not fit a `double`", line }
          else
            let n := digitsVal whole
            if n < 2 ^ 64 then push (.int n) r3
            else .error { msg := s!"integer literal `{n}` does not fit a 64-bit value", line }
    else match r with
      | c2 :: r' =>
        let two := String.ofList [c, c2]
        if symbols2.contains two then push (.sym two) r'
        else if symbols1.contains c then push (.sym c.toString) r
        else .error { msg := s!"unexpected character `{c}`", line }
      | [] =>
        if symbols1.contains c then push (.sym c.toString) r
        else .error { msg := s!"unexpected character `{c}`", line }

/-! ## Surface syntax -/

inductive SExpr
  | int (n : Nat)
  | float (bits : UInt32)
  | double (bits : UInt64)
  /-- `@"text"` -/
  | string (bytes : List (BitVec 8))
  /-- `YES` or `NO` -/
  | bool (yes : Bool)
  | var (x : String)
  | index (a : String) (e : SExpr)
  | bin (op : BinOp) (a b : SExpr)
  | neg (a : SExpr)
  | rem (a b : SExpr)
  | fma (a b c : SExpr)
  | cmp (c : Cmp) (a b : SExpr)
  | bit (op : IOp) (a b : SExpr)
  /-- `&&` or `||`: `b` runs only if `a` does not settle it -/
  | logic (and : Bool) (a b : SExpr)
  | not (a : SExpr)
  /-- `c ? a : b`: only one of them is worked out -/
  | cond (c a b : SExpr)
  | cast (t : GTy) (a : SExpr)
  /-- `[iface label:arg …]` -/
  | call (iface selector : String) (args : List SExpr)
  /-- the same with a struct in front: `[balls[i] moveBy:dt]` -/
  | send (to : SExpr) (selector : String) (args : List SExpr)
  /-- a block: its parameters with their types, and the tokens of its body, up to its `}` -/
  | block (params : List (String × String)) (body : List Tok) (line : Nat)
  deriving Repr, Inhabited

/-- What a piece of a format takes: text, or `%@`, `%d`, `%zu`, `%.2f`, `%c`. -/
inductive Piece
  | text | string | integer | size | real (places : Nat) | byte
  deriving Repr, Inhabited, DecidableEq

def Piece.show : Piece → String
  | .text => "text" | .string => "%@" | .integer => "%d" | .size => "%zu" | .real n => s!"%.{n}f" | .byte => "%c"

/-- The array that grows. -/
def growingName : String := "WYVMutableArray"
/-- From strings to numbers. It is a `growing` of the type `dictionary T`, until `Wyve.Dictionary`. -/
def dictionaryName : String := "WYVMutableDictionary"
def arrayName : String := "WYVArray"
/-- One that does not change once it is made. -/
def constantName : String := "WYVDictionary"

inductive SStmt
  /-- `WYVLog(@"…", …);`, its format taken apart -/
  | log (parts : List (Piece × SExpr)) (line : Nat)
  | assign (arr : String) (idx : SExpr) (add : Bool) (rhs : SExpr) (line : Nat)
  | setVar (x : String) (add : Bool) (e : SExpr) (line : Nat)
  | decl (ty : GTy) (x : String) (e : SExpr) (line : Nat)
  | ite (c : SExpr) (a b : List SStmt) (line : Nat)
  /-- `step` comes after the body, and after a `continue` -/
  | while (c : SExpr) (body step : List SStmt) (line : Nat)
  | ret (e : Option SExpr) (line : Nat)
  | expr (e : SExpr) (line : Nat)
  /-- `break`, or `continue` -/
  | leave (stay : Bool) (line : Nat)
  /-- `Ball b = balls[i];`, or with a value for each field, `Ball b = {1.0f, 2.0f};` -/
  | record (type x : String) (e : List SExpr) (list : Bool) (line : Nat)
  /-- `Ball balls[len];` -/
  | records (type x : String) (len : SExpr) (line : Nat)
  /-- `WYVArray<int> *x = [WYVArray<int> arrayWithLength:n];`, or from a call that returns one -/
  | pointer (type x : String) (e : SExpr) (line : Nat)
  /-- `WYVMutableArray<int> *x = [WYVMutableArray<int> arrayWithCapacity:n];` -/
  | growing (type x : String) (room : SExpr) (line : Nat)
  /-- `@autoreleasepool { … }` -/
  | pool (body : List SStmt) (line : Nat)
  /-- `int x[len];` -/
  | buffer (ty : GTy) (x : String) (len : SExpr) (line : Nat)
  /-- `for (iv = lo; iv + sub < hi; iv++)` -/
  | loop (iv : String) (lo sub : Nat) (hi : SExpr) (body : List SStmt) (line : Nat)
  deriving Repr, Inhabited

structure Contracts where
  effect : Option Effect := none
  vectorize : Option Vectorize := none
  bounds : Lengths := []
  limits : List (String × Nat) := []
  airborne : Bool := false
  accel : Option Accel := none
  threads : Nat := 1
  peak : Option Goal := none
  /-- Directives seen, to refuse a repeated one. -/
  seen : List String := []
  deriving Repr, Inhabited

structure Sig where
  selector : String
  first : String
  params : List Param
  ret : Option GTy
  /-- what a returned array holds; with `givesString`, it is a string -/
  gives : Option GTy := none
  givesString : Bool := false
  /-- the struct it returns: `ret` is its first field, and `also` are the others -/
  givesStruct : Option String := none
  also : List GTy := []
  contracts : Contracts
  line : Nat
  /-- declared with `-`: it has a `self` -/
  method : Bool := false
  /-- the parameters as written, and which are structs; `params` has their fields -/
  shape : List (String × Option Record) := []
  /-- the parameters that are a struct by value; `params` has their fields -/
  values : List String := []
  /-- the parameters that are strings; `params` has their bytes and length -/
  strings : List String := []
  /-- the parameters that are arrays the function can grow, and what they hold -/
  grows : List (String × String) := []
  /-- the parameters that are a `WYVArray`: arrays that bring how much is in them along, and that
      the function only reads -/
  reads : List String := []
  deriving Repr, Inhabited

/-- `- moveBy:`. The types are not part of it. -/
def Sig.shown (s : Sig) : String := s!"{if s.method then "-" else "+"} {s.selector}"

/-- The same method, as far as Objective-C is concerned. -/
def Sig.isSame (a b : Sig) : Bool := a.method == b.method && a.selector == b.selector

/-- The start of a label for what is made from a method: its versions with a block, and the blocks in
    it. A `$` follows, which is not in it, so no method's stem is the start of another's. -/
def Sig.stem (s : Sig) : String :=
  s!"{if s.method then "_" else ""}{(s.selector.replace "_" "_1").replace ":" "_"}"

structure Module where
  ifaces : List (String × List Sig × Nat)
  impls : List (String × List (Sig × List SStmt) × Nat)
  /-- named literals, usable from where they are declared -/
  consts : List (String × SExpr) := []
  structs : List (String × Fields) := []
  /-- the fields that are structs: in which, which, and of what type. As written, `structs` has a `u8` for
      each; `Module.settle` puts their fields there instead. -/
  parts : List (String × String × String) := []
  /-- the fields that are strings: in which struct, and which. `Module.settle` moves them here from `parts`. -/
  texts : List (String × String) := []
  /-- of the structs that have some inside: where each field starts, and the size -/
  layouts : List (String × List Nat × Nat) := []
  /-- the structs with `@layout(columns)` -/
  columnar : List String := []
  /-- the file each constant is in, in the same order; then, for each file, those it sees -/
  constsIn : List Nat := []
  constsOf : List (List (String × SExpr)) := []
  deriving Inhabited

abbrev P := StateT (List Tok) (Except Diag)

def peek : P Tok := do return (← get).headD ⟨.eof, 0⟩
def next : P Tok := do let t ← peek; modify List.tail; return t
def failAt {α} (line : Nat) (msg : String) : P α := throw { msg, line }
def unsup {α} (line : Nat) (what : String) : P α :=
  throw { msg := s!"{what} is not implemented in the Lean core yet", line, unsupported := true }

def TokKind.show : TokKind → String
  | .at n => s!"`@{n}`" | .ident n => s!"`{n}`" | .int n => s!"`{n}`"
  | .import _ => "`#import`" | .string _ => "a string" | .double _ => "double literal" | .float _ => "float literal" | .sym s => s!"`{s}`" | .eof => "end of file"

def expect (s : String) : P Unit := do
  let t ← next
  unless t.kind == .sym s do failAt t.line s!"expected `{s}`, found {t.kind.show}"

def isSym (s : String) : P Bool := do return (← peek).kind == .sym s

def keywords : List String :=
  ["for", "return", "const", "void", "float", "double", "char", "long", "WYVByte", "WYVInt64", "WYVUInt64", "int", "BOOL", "YES", "NO", "if", "else", "while", "shuffle", "break", "continue",
   "in", "out", "inout", "oneway", "bycopy", "byref"]

/-- A selector label. As in Objective-C it may be any word: `in:`, `for:`, `if:`. -/
def label : P String := do
  let t ← next
  match t.kind with
  | .ident n => return n
  | k => failAt t.line s!"expected a selector label, found {k.show}"

/-- The name of a parameter, variable or interface, which may not be a keyword. -/
def ident (what : String) : P String := do
  let t ← next
  match t.kind with
  | .ident n =>
    if keywords.contains n then failAt t.line s!"`{n}` is reserved; expected {what}" else return n
  | k => failAt t.line s!"expected {what}, found {k.show}"

def nat (what : String) : P Nat := do
  let t ← next
  match t.kind with
  | .int n => return n
  | k => failAt t.line s!"expected {what}, found {k.show}"

partial def commaList {α} (item : P α) : P (List α) := do
  let a ← item
  if ← isSym "," then expect ","; return a :: (← commaList item)
  else return [a]

/-- What is between `@[` or `@{` and what ends it. A comma may come last. -/
partial def parseListed {α} (stop : String) (item : P α) : P (List α) := do
  if ← isSym stop then expect stop; return []
  let a ← item
  if ← isSym "," then expect ","; return a :: (← parseListed stop item)
  expect stop
  return [a]

def parseEffect (line : Nat) : P Effect := do
  expect "("
  let clauses ← commaList do
    let t ← peek
    let kind ← ident "`reads` or `writes`"
    unless kind == "reads" || kind == "writes" do
      failAt t.line s!"unknown effect clause `{kind}` (expected `reads` or `writes`)"
    expect "("
    let ns ← if ← isSym ")" then pure [] else commaList (ident "a parameter name")
    expect ")"
    return (kind, ns)
  expect ")"
  if (clauses.map (·.1)).eraseDups.length != clauses.length then
    failAt line "duplicate clause in @effect"
  let get k := (clauses.lookup k).getD []
  return ⟨get "reads", get "writes"⟩

def parseVectorize (line : Nat) : P Vectorize := do
  expect "("
  let args ← commaList do
    let t ← peek
    let k ← ident "a @vectorize argument"
    if k == "require" then return (k, 0)
    if k == "width" || k == "interleave" then
      expect ":"
      let n ← nat s!"a number after `{k}:`"
      unless n > 0 && n ≤ 1024 && n.isPowerOfTwo do
        failAt t.line s!"`{k}` must be a power of two between 1 and 1024"
      return (k, n)
    unsup t.line s!"@vectorize({k})"
  expect ")"
  if (args.map (·.1)).eraseDups.length != args.length then
    failAt line "duplicate argument in @vectorize"
  if (args.lookup "require").isNone then unsup line "@vectorize without `require`"
  return ⟨args.lookup "width", args.lookup "interleave"⟩

/-- `(x: item, y: item)` with distinct names. -/
def parsePairs {α} (line : Nat) (what : String) (item : P α) : P (List (String × α)) := do
  expect "("
  let ps ← commaList do
    let x ← ident "a parameter name"
    expect ":"
    return (x, ← item)
  expect ")"
  if (ps.map (·.1)).eraseDups.length != ps.length then failAt line s!"duplicate name in @{what}"
  return ps

/-- The most places `%.Nf` can ask for. -/
def maxPlaces : Nat := 20

/-- Take a format apart: its text, and between that what is to be filled in. -/
def splitFormat (line : Nat) (cs : List (BitVec 8)) : P (List (Sum (List (BitVec 8)) Piece)) := do
  let ch (b : BitVec 8) := Char.ofNat b.toNat
  let mut out : List (Sum (List (BitVec 8)) Piece) := []
  let mut text : List (BitVec 8) := []
  let mut rest := cs
  repeat
    let b :: r := rest | break
    rest := r
    if ch b != '%' then text := text ++ [b]; continue
    let spec := String.ofList ((r.take 6).map ch)
    let digits := ((r.drop 1).takeWhile fun b => (ch b).isDigit).map ch
    let found : Option Piece × Nat ←
      if spec.startsWith "%" then pure (none, 1)
      else if spec.startsWith "@" then pure (some .string, 1)
      else if spec.startsWith "d" then pure (some .integer, 1)
      else if spec.startsWith "zu" then pure (some .size, 2)
      else if spec.startsWith "c" then pure (some .byte, 1)
      else if spec.startsWith "f" then pure (some (.real 6), 1)
      else if spec.startsWith "." && !digits.isEmpty && ((r.drop (1 + digits.length)).head?.map ch) == some 'f' then do
        let n := digitsVal digits
        if n > maxPlaces then failAt line s!"`%.{n}f`: at most {maxPlaces} places"
        pure (some (.real n), digits.length + 2)
      else failAt line s!"unknown `%{(spec.toList.takeWhile fun c => c.isAlphanum || c == '.' || c == '-' || c == '+' || c == '#') |> String.ofList}` in a format; there are `%@` for a string, `%d`, `%zu` for a `WYVUInt64`, `%f`, `%.2f`, `%c` for a `WYVByte`, and `%%`"
    rest := r.drop found.2
    match found.1 with
    | none => text := text ++ [b]
    | some p =>
      if !text.isEmpty then out := out ++ [.inl text]
      text := []
      out := out ++ [.inr p]
  if !text.isEmpty then out := out ++ [.inl text]
  return out

/-- The class of the functions that `stringWithFormat:` goes to, one for each format. -/
def formatName : String := "WYVFormat"

/-- What a function of `WYVFormat` makes, as the start of its name: `s_x3a20_u` is `%@: %zu`. -/
def formatKey (ps : List (Sum (List (BitVec 8)) Piece)) : String :=
  let hex (b : BitVec 8) := String.ofList ((Nat.toDigits 16 (b.toNat + 256)).drop 1)
  "_".intercalate <| ps.map fun
    | .inl text => "x" ++ String.join (text.map hex)
    | .inr .string => "s" | .inr .integer => "d" | .inr .size => "u" | .inr .byte => "c" | .inr (.real n) => s!"f{n}"
    | .inr .text => "x"

/-- `formatKey` read back. -/
def formatOf (key : String) : List (Sum (List (BitVec 8)) Piece) :=
  let rec bytes : List Char → List (BitVec 8)
    | a :: b :: r => BitVec.ofNat 8 (("0123456789abcdef".toList.idxOf a) * 16 + "0123456789abcdef".toList.idxOf b) :: bytes r
    | _ => []
  (key.splitOn "_").map fun k => match k.toList with
    | 'x' :: r => .inl (bytes r)
    | 's' :: _ => .inr .string | 'd' :: _ => .inr .integer | 'u' :: _ => .inr .size | 'c' :: _ => .inr .byte
    | _ :: r => .inr (.real ((String.ofList r).toNat?.getD 0))
    | [] => .inl []

/-- The format `name` was given, with its values. Strings that are written out become part of it. -/
def formatted (line at_ : Nat) (format : List (BitVec 8)) (args : List SExpr) : P SExpr := do
  let pieces ← splitFormat at_ format
  let wanted := (pieces.filter (· matches .inr _)).length
  unless wanted == args.length do
    failAt line s!"this format takes {wanted} value{if wanted == 1 then "" else "s"}, and {args.length} {if args.length == 1 then "is" else "are"} given"
  let mut left := args
  let mut out : List (Sum (List (BitVec 8)) Piece) := []
  let mut values : List SExpr := []
  for p in pieces do
    let (p, value) ← match p, left with
      | .inr .string, .string b :: rest => left := rest; pure (.inl b, none)
      | .inr q, a :: rest => left := rest; pure (.inr q, some a)
      | p, _ => pure (p, none)
    values := values ++ value.toList
    out := match p, out.getLast? with
      | .inl b, some (.inl a) => out.dropLast ++ [.inl (a ++ b)]
      | p, _ => out ++ [p]
  if values.isEmpty then return .string (out.flatMap fun | .inl b => b | _ => [])
  return .call formatName (String.join ((formatKey out :: values.tail.map fun _ => "and").map (· ++ ":"))) values

/-- The names of the value types. -/
def typeNames : List (String × GTy) :=
  [("int", .i32), ("WYVUInt64", .u64), ("float", .f32), ("double", .f64),
   ("WYVByte", .u8), ("WYVInt64", .i64), ("BOOL", .bool)]

/-- C's names for types whose size or sign C leaves open, and what to write instead. -/
def notHere : List (String × String) :=
  [("char", "`WYVByte`, 0 to 255"), ("long", "`WYVInt64`, 64 bits everywhere"), ("short", "`int`"), ("unsigned", "`WYVUInt64`"), ("size_t", "`WYVUInt64`")]

def typeNamed (t : Tok) (n : String) (what : String) : P GTy :=
  match typeNames.lookup n with
  | some ty => return ty
  | none => if n == "bool" || n == "_Bool" then failAt t.line s!"write `BOOL` for `{n}`" else
  match notHere.lookup n with
  | some other => failAt t.line s!"`{n}` differs between machines in C; write {other}"
  | none => unsup t.line s!"{what} `{n}`"

/-- What stands between `<` and `>` after the name of a container. -/
def parseHeld : P String := do
  expect "<"
  let t ← next
  let .ident ty := t.kind | failAt t.line "expected what it holds"
  expect ">"
  return ty

/-- The name of a type that is a value: a number, a struct or a string. -/
def typeWord : P String := do
  let t ← next
  let .ident n := t.kind | failAt t.line s!"expected a type, found {t.kind.show}"
  if (notHere.lookup n).isSome then discard <| typeNamed t n "type"
  return n

/-- ` (^)(Ball a, Ball b)`, after what the block returns. The names say something to a reader only.
    It is a struct called `^int|Ball|Ball`, until `Wyve.Blocks`. -/
def parseBlockType (ret : String) : P Ty := do
  let line := (← peek).line
  expect "("; expect "^"
  if let .ident x := (← peek).kind then failAt line s!"the name comes after the type: `({ret} (^)(…)){x}`"
  expect ")"; expect "("
  if (← peek).kind == .ident "void" then discard next
  let mut types : List String := []
  while !(← isSym ")") do
    unless types.isEmpty do expect ","
    types := types ++ [← typeWord]
    if ← isSym "*" then unsup line "a pointer as the parameter of a block"
    if let .ident _ := (← peek).kind then discard next
  expect ")"
  return .record ("|".intercalate (("^" ++ ret) :: types)) false false

def parseType : P Ty := do
  let t ← next
  let (isConst, t) ← if t.kind == .ident "const" then pure (true, ← next) else pure (false, t)
  match t.kind with
  | .ident n =>
    if n == "void" && (← isSym "(") then return ← parseBlockType n
    if n == growingName || n == dictionaryName then
      if isConst then unsup t.line s!"a `const` `{n}`"
      let ty ← parseHeld
      expect "*"
      return .record ((if n == growingName then "growing " else "dictionary ") ++ ty) true false
    if n == arrayName then
      if isConst then failAt t.line s!"a `{arrayName}` is only read as it is: leave out the `const`"
      let ty ← parseHeld
      expect "*"
      return .record ("reading " ++ ty) true true
    if n == constantName then unsup t.line s!"a `{n}` as a parameter; `{dictionaryName}` can be one. This"
    if (typeNames.lookup n).isNone && (notHere.lookup n).isNone then
      -- a struct, if it is anything; that is settled once the whole file is read
      let pointer ← isSym "*"
      if pointer then expect "*"
      return .record n pointer isConst
    let ty ← typeNamed t n "type"
    if ← isSym "(" then return ← parseBlockType n
    if ← isSym "*" then expect "*"; return .pointer ty isConst
    if isConst then failAt t.line "`const` applies to pointers only"
    return .value ty
  | k => failAt t.line s!"expected a type, found {k.show}"

def parseParam : P Param := do
  expect "("
  let mut noalias := false
  while (match (← peek).kind with | .at _ => true | _ => false) do
    let t ← next
    match t.kind with
    | .at "noalias" => noalias := true
    | .at n => unsup t.line s!"parameter qualifier `@{n}`"
    | _ => pure ()
  let t ← peek
  let ty ← parseType
  expect ")"
  if noalias && !(ty.elem.isSome || ty matches .record _ true _) then failAt t.line "@noalias applies to pointers only"
  return ⟨← ident "a parameter name", ty, noalias⟩

partial def parseParts : P (List (String × Param)) := do
  match (← peek).kind with
  | .ident _ | .sym ":" =>
    -- as in Objective-C, all labels but the first can be left out: `+ (int)from:(int)a :(int)b`
    let l ← if ← isSym ":" then pure "" else label
    expect ":"
    let p ← parseParam
    return (l, p) :: (← parseParts)
  | _ => return []

/-- `<int>`, after the name of a kind of array. -/
def parseHolds : P String := do
  expect "<"
  let t ← next
  let .ident ty := t.kind | failAt t.line "expected what the array holds"
  if (notHere.lookup ty).isSome then discard <| typeNamed t ty "type"
  expect ">"
  return ty

/-- `+ (void)label:(type)name …`, after its contracts. -/
def parseSig (contracts : Contracts) : P Sig := do
  let line := (← peek).line
  let method ← isSym "-"
  if method then expect "-" else expect "+"
  expect "("
  let t ← next
  let (ret, gives, givesString, givesStruct) ← match t.kind with
    | .ident "void" => pure (none, none, false, none)
    | .ident "WYVString" => pure (none, some GTy.u8, true, none)
    | .ident "WYVArray" => do
      let ty ← typeNamed t (← parseHolds) "element type"
      expect "*"
      pure (none, some ty, false, none)
    | .ident n => do
      -- not a type of the language: a struct, if there is one of that name
      if (typeNames.lookup n).isNone && (notHere.lookup n).isNone && !keywords.contains n && n != "bool" && n != "_Bool" && (← isSym ")") then
        pure (none, none, false, some n)
      else
        let ty ← typeNamed t n "return type"
        if ← isSym "*" then expect "*"; pure (none, some ty, false, none)
        else pure (some ty, none, false, none)
    | k => failAt t.line s!"expected a return type, found {k.show}"
  expect ")"
  let name ← label
  let parts ← if ← isSym ":" then do
      expect ":"
      let p ← parseParam
      pure ((name, p) :: (← parseParts))
    else pure []
  let first := name
  let params := parts.map (·.2)
  if (params.map (·.name)).eraseDups.length != params.length then
    failAt line "duplicate parameter name"
  return { method, selector := if parts.isEmpty then name else String.join (parts.map (·.1 ++ ":")), first, params, ret, gives, givesString, givesStruct, contracts, line }

/-- `n`, or `m * n` for a matrix. -/
def parseLength : P String := do
  let a ← ident "a length parameter"
  if ← isSym "*" then expect "*"; return s!"{a}*{← ident "a length parameter"}"
  return a

partial def parseContracts (c : Contracts) : P Contracts := do
  let t ← peek
  let .at name := t.kind | return c
  if name == "end" then return c
  discard next
  if c.seen.contains name then failAt t.line s!"duplicate @{name}"
  let c := { c with seen := name :: c.seen }
  match name with
  | "effect" => parseContracts { c with effect := some (← parseEffect t.line) }
  | "vectorize" => parseContracts { c with vectorize := some (← parseVectorize t.line) }
  | "bounds" => parseContracts { c with bounds := ← parsePairs t.line name parseLength }
  | "limit" => parseContracts { c with limits := ← parsePairs t.line name (nat "a number") }
  | "peak" => do
    expect "("
    let percent ← nat "a percentage"
    expect "%"
    unless 1 ≤ percent && percent ≤ 100 do failAt t.line "@peak takes 1% to 100%"
    let size ← if ← isSym "," then do
        expect ","
        let a ← ident "`at`"
        unless a == "at" do failAt t.line s!"unknown argument `{a}` of @peak (expected `at`)"
        expect ":"
        let n ← nat "a number of elements"
        unless 1 ≤ n && n ≤ 2 ^ 26 do failAt t.line "@peak measures with 1 to 67108864 elements"
        pure (some n)
      else pure none
    expect ")"
    parseContracts { c with peak := some ⟨percent, size, t.line⟩ }
  | "profile" => do
    expect "("
    let p ← ident "a profile name"
    unless p == "airborne" do failAt t.line s!"unknown profile `{p}` (expected `airborne`)"
    expect ")"
    parseContracts { c with airborne := true }
  | "outer" | "transpose" | "product" | "scan" => do
    expect "("
    let k ← ident "`require`"
    unless k == "require" do failAt t.line s!"unknown argument `{k}` of @{name} (expected `require`)"
    let mut c := c
    if name == "product" then
      if ← isSym "," then
        expect ","
        let a ← ident "`threads`"
        unless a == "threads" do failAt t.line s!"unknown argument `{a}` of @product (expected `threads`)"
        expect ":"
        let n ← nat "a number"
        unless 1 ≤ n && n ≤ teamMost do failAt t.line s!"@product takes 1 to {teamMost} threads"
        c := { c with threads := n }
    expect ")"
    if c.accel.isSome then failAt t.line "@outer, @transpose, @product and @scan exclude each other"
    parseContracts { c with accel := some (if name == "outer" then .outer else if name == "scan" then .scan else if name == "product" then .product else .transpose) }
  | n => unsup t.line s!"contract `@{n}`"

/-- `float x, y;` -/
def parseFieldLine : P (List (String × GTy × Option String)) := do
  let t ← peek
  if ← isSym "*" then unsup t.line "a pointer in a struct"
  let ty ← match (← next).kind with
    | .ident n =>
      -- see `Texts.lean`
      if n == "WYVString" then pure (GTy.u64, some n)
      -- not a type of the language: a struct, if there is one of that name
      else if (typeNames.lookup n).isNone && (notHere.lookup n).isNone && !keywords.contains n && n != "bool" && n != "_Bool" && !["WYVArray", growingName, dictionaryName].contains n then pure (GTy.u8, some n)
      else pure (← typeNamed t n "a field of type", none)
    | k => failAt t.line s!"expected the type of a field, found {k.show}"
  if ← isSym "*" then unsup t.line "a pointer in a struct"
  let names ← commaList (ident "a field name")
  expect ";"
  return names.map (·, ty.1, ty.2)

/-- The fields of a `typedef struct`, up to its `}`. -/
partial def parseFields : P (List (String × GTy × Option String)) := do
  if ← isSym "}" then expect "}"; return []
  return (← parseFieldLine) ++ (← parseFields)

/-- `@property (nonatomic) float x, y;` -/
def parseProperty : P (List (String × GTy × Option String)) := do
  discard next
  if ← isSym "(" then
    expect "("
    for a in ← commaList next do
      match a.kind with
      -- what they say is so anyway: a struct is a value, and has no locks
      | .ident "nonatomic" | .ident "assign" | .ident "readwrite" => pure ()
      | .ident "readonly" => unsup a.line "`readonly`"
      | .ident n => failAt a.line s!"`{n}` has no meaning here: a struct is a value, so nothing is retained, copied or locked"
      | k => failAt a.line s!"expected an attribute of the property, found {k.show}"
    expect ")"
  parseFieldLine

/-- `.x`, or `.x.y`, if there is one. -/
partial def parseField (a : String) : P String := do
  if ← isSym "." then
    expect "."
    parseField s!"{a}.{← ident "a field name"}"
  else return a

/-- The methods up to `@end`, and the properties among them. -/
partial def parseIface : P (List Sig × List (String × GTy × Option String)) := do
  if (← peek).kind == .at "property" then
    let ps ← parseProperty
    let (ss, more) ← parseIface
    return (ss, ps ++ more)
  let c ← parseContracts {}
  let t ← peek
  if t.kind == .at "end" then
    unless c.seen.isEmpty do failAt t.line "contract without a kernel declaration"
    discard next
    return ([], [])
  let s ← parseSig c
  expect ";"
  let (ss, ps) ← parseIface
  return (s :: ss, ps)

mutual
/-- As in C, loosest first: `||`, `&&`, `|`, `^`, `&`, `==`, `<`, `<<`, `+`, `*`. -/
partial def parseExpr : P SExpr := do
  let c ← parseLevel 0
  if ← isSym "?" then
    discard next
    let a ← parseExpr
    expect ":"
    return .cond c a (← parseExpr)
  return c

partial def parseLevel (level : Nat) : P SExpr := do
  let ops : List (String × (SExpr → SExpr → SExpr)) := match level with
    | 0 => [("||", .logic false)]
    | 1 => [("&&", .logic true)]
    | 2 => [("|", .bit .or)]
    | 3 => [("^", .bit .xor)]
    | 4 => [("&", .bit .and)]
    | 5 => [("==", .cmp .eq), ("!=", .cmp .ne)]
    | 6 => [("<", .cmp .lt), ("<=", .cmp .le), (">", .cmp .gt), (">=", .cmp .ge)]
    | 7 => [("<<", .bit .shl), (">>", .bit .shr)]
    | _ => [("+", .bin .add), ("-", .bin .sub)]
  let operand := if level < 8 then parseLevel (level + 1) else parseTerm
  let mut a ← operand
  repeat
    let .sym s := (← peek).kind | break
    let some make := ops.lookup s | break
    discard next
    a := make a (← operand)
  return a

partial def parseTerm : P SExpr := do
  let mut a ← parseUnary
  repeat
    if ← isSym "*" then discard next; a := .bin .mul a (← parseUnary)
    else if ← isSym "/" then discard next; a := .bin .div a (← parseUnary)
    else if ← isSym "%" then discard next; a := .rem a (← parseUnary)
    else break
  return a

partial def parseUnary : P SExpr := do
  if ← isSym "-" then discard next; return .neg (← parseUnary)
  if ← isSym "+" then discard next; return ← parseUnary
  if ← isSym "!" then discard next; return .not (← parseUnary)
  -- `~a` is `a ^ -1`; the elaborator gives the -1 its width
  if ← isSym "~" then discard next; return .bit .xor (← parseUnary) (.neg (.int 1))
  let t ← peek
  match t.kind with
  | .int n => discard next; return .int n
  | .float b => discard next; return .float b
  | .double b => discard next; return .double b
  | .string b => discard next; return .string b
  | .sym "[" =>
    discard next
    let literal ← match (← peek).kind with
      | .string b => discard next; pure (some (SExpr.string b))
      -- `[[a trimmed] intValue]`
      | .sym "[" => some <$> parseUnary
      | .sym "(" => some <$> parseUnary
      | _ => pure none
    let head ← if literal.isSome then pure "" else match (← peek).kind with
      | .ident "WYVArray" => do
        discard next
        let ty ← parseHolds
        let how := s!"`[{arrayName}<{ty}> arrayWithLength:n]`"
        let l ← peek
        unless l.kind == .ident "arrayWithLength" do failAt l.line s!"expected {how}"
        discard next
        expect ":"
        let n ← parseExpr
        expect "]"
        return .call ty "alloc:" [n]
      | .ident n => if (typeNames.lookup n).isSome then discard next; pure n else parseField (← ident "an interface or a struct")
      | _ => ident "an interface or a struct"
    let to : Option SExpr ← if ← isSym "[" then do
        expect "["
        let i ← parseExpr
        expect "]"
        pure (some (.index (← parseField head) i))
      else pure literal
    -- `[ball energy]`, or `[ball moveBy:dt]`
    let first ← label
    if first == "alloc" then
      let of := if head.isEmpty then "int" else head
      failAt t.line s!"nothing is allocated by itself here: a pool holds arrays, and `[{arrayName}<{of}> arrayWithLength:n]` makes one"
    if first == "stringWithFormat" && head == "WYVString" then
      expect ":"
      let f ← next
      let .string format := f.kind
        | failAt f.line "the format of `stringWithFormat:` must be a literal, as it is read by the compiler; for a string, `[WYVString stringWithFormat:@\"%@\", name]`"
      let args ← if ← isSym "," then do expect ","; commaList parseExpr else pure []
      expect "]"
      let made ← formatted t.line f.line format args
      if ← isSym "." then return .send made (← parseField "") []
      return made
    let (selector, args) ← if ← isSym "]" then pure (first, []) else do
      expect ":"
      let e ← parseExpr
      let rest ← parseArgs
      pure (String.join ((first :: rest.map (·.1)).map (· ++ ":")), e :: rest.map (·.2))
    expect "]"
    let made : SExpr := match to with
      | some to => .send to selector args
      | none => .call head selector args
    -- a field of what it returns
    if ← isSym "." then
      return .send made (← parseField "") []
    return made
  | .sym "(" =>
    -- `(Ball){1, 2, 3}`
    if let _ :: ⟨.ident type, _⟩ :: ⟨.sym ")", _⟩ :: ⟨.sym "{", _⟩ :: _ := ← get then
      discard next; discard next; expect ")"; expect "{"
      let es ← commaList parseExpr
      expect "}"
      return .call type "#make" es
    discard next
    if let .ident n := (← peek).kind then
      if (typeNames.lookup n).isSome || (notHere.lookup n).isSome then
        let ty ← typeNamed t n "type"
        discard next
        expect ")"
        return .cast ty (← parseUnary)
    let e ← parseExpr
    expect ")"
    return e
  | .ident "YES" => discard next; return .bool true
  | .ident "NO" => discard next; return .bool false
  | .ident _ =>
    let x ← ident "an expression"
    if x == "true" || x == "false" then failAt t.line s!"write `{if x == "true" then "YES" else "NO"}` for `{x}`"
    if ← isSym "(" then
      discard next
      if x != "fma" then return .call ("^" ++ x) "" (← parseListed ")" parseExpr)
      let a ← parseExpr; expect ","
      let b ← parseExpr; expect ","
      let c ← parseExpr; expect ")"
      return .fma a b c
    if ← isSym "[" then
      discard next
      let e ← parseExpr
      if ← isSym ":" then unsup t.line "a slice"
      expect "]"
      let y ← parseField x
      if y != x then if ← isSym "[" then
        discard next
        let i ← parseExpr
        expect "]"
        return .send (.index y e) "#character:" [i]
      return .index y e
    let y ← parseField x
    -- a character of a string in a struct
    if y != x then if ← isSym "[" then
      discard next
      let e ← parseExpr
      expect "]"
      return .index y e
    return .var y
  | .sym "@[" => failAt t.line s!"give this array a name first: `{arrayName}<int> *xs = @[…];`"
  | .sym "@{" => failAt t.line s!"give this dictionary a name first: `{constantName}<int> *d = @\{…};`"
  -- `^(int a, Ball b) { … }`. What it returns follows from what it is passed to, but may be said
  | .sym "^" =>
    discard next
    if let .ident _ := (← peek).kind then discard next
    let ps ← if ← isSym "(" then do
        discard next
        if (← peek).kind == .ident "void" then discard next
        parseListed ")" do return (← typeWord, ← ident "a name for what the block gets")
      else pure []
    expect "{"
    let rec body : Nat → List Tok → List Tok
      | depth, t :: ts =>
        let depth := if t.kind == .sym "{" || t.kind == .sym "@{" then depth + 1 else if t.kind == .sym "}" then depth - 1 else depth
        t :: if depth == 0 then [] else body depth ts
      | _, [] => []
    let inner := body 1 (← get)
    modify (·.drop inner.length)
    return .block ps inner t.line
  | k => failAt t.line s!"expected an expression, found {k.show}"

partial def parseArgs : P (List (String × SExpr)) := do
  match (← peek).kind with
  | .ident _ | .sym ":" =>
    let l ← if ← isSym ":" then pure "" else label
    expect ":"
    let e ← parseExpr
    return (l, e) :: (← parseArgs)
  | _ => return []
end

def parseCond : P SExpr := do
  expect "("
  let c ← parseExpr
  expect ")"
  return c

/-- Does what comes next, up to where the brackets close, name `x`? A label may. -/
def namesNext (x : String) : P Bool := do
  let rec go : Nat → List Tok → Bool
    | depth, t :: ts =>
      let depth := match t.kind with
        | .sym s => if ["@[", "@{", "[", "{"].contains s then depth + 1 else if ["]", "}"].contains s then depth - 1 else depth
        | _ => depth
      (t.kind == .ident x && ts.head?.any (·.kind != .sym ":")) || (depth > 0 && go depth ts)
    | _, [] => false
  return go 0 (← get)

/-- `@[1, 2]`, or `[@[1, 2] mutableCopy]`, as the array `x`. It is made, then filled. -/
def parseMade (type x : String) (changes : Bool) (line : Nat) : P (List SStmt) := do
  if ← namesNext x then failAt line s!"`{x}` is not there yet"
  if changes then expect "["
  expect "@["
  let es ← parseListed "]" parseExpr
  if changes then
    unless (← ident "`mutableCopy`") == "mutableCopy" do failAt line "expected `[@[…] mutableCopy]`"
    expect "]"
  let add := es.map fun e => SStmt.expr (.call x "addObject:" [e]) line
  if changes || type == "WYVString" then
    return .growing type x (.int (max 8 es.length)) line :: add ++ if changes then [] else [.growing "frozen" x (.int 0) line]
  return .pointer type x (.call type "alloc:" [.int es.length]) line ::
    es.zipIdx.map fun (e, i) => .assign x (.int i) false e line

/-- `@{@"a": 1}`, or `[@{@"a": 1} mutableCopy]`, as the dictionary `x`. -/
def parseMadeKeys (type x : String) (changes : Bool) (line : Nat) : P (List SStmt) := do
  if ← namesNext x then failAt line s!"`{x}` is not there yet"
  if changes then expect "["
  expect "@{"
  let es ← parseListed "}" do
    let k ← parseExpr
    expect ":"
    return (k, ← parseExpr)
  if changes then
    unless (← ident "`mutableCopy`") == "mutableCopy" do failAt line "expected `[@{…} mutableCopy]`"
    expect "]"
  let texts := es.filterMap fun (k, _) => match k with | .string b => some b | _ => none
  if texts.eraseDups.length != texts.length then failAt line "a key is in here twice"
  return .growing s!"dictionary {type}" x (.int 0) line :: es.map (fun (k, e) => SStmt.assign x k false e line) ++
    if changes then [] else [.growing "frozen" x (.int 0) line]

/-- What `+=` and the like work out, but for `+=` itself. -/
def assigning : List (String × (SExpr → SExpr → SExpr)) :=
  [("-=", .bin .sub), ("*=", .bin .mul), ("/=", .bin .div), ("%=", .rem), ("&=", .bit .and), ("|=", .bit .or), ("^=", .bit .xor)]

/-- A statement that changes a variable, or an element of an array, up to its `;`. -/
partial def parseChange (line : Nat) : P SStmt := do
  let one (x : String) (up : Bool) : SStmt := .setVar x false (.bin (if up then .add else .sub) (.var x) (.int 1)) line
  if (← isSym "++") || (← isSym "--") then
    let up ← isSym "++"
    discard next
    return one (← parseField (← ident "a variable")) up
  let n ← ident "a variable"
  let ix ← if ← isSym "[" then do
      discard next
      let ix ← parseExpr
      if ← isSym ":" then unsup line "a slice"
      expect "]"
      pure (some ix)
    else pure none
  let n ← parseField n
  let set (add : Bool) (e : SExpr) : SStmt := match ix with | some i => .assign n i add e line | none => .setVar n add e line
  let now : SExpr := match ix with | some i => .index n i | none => .var n
  let t ← next
  match t.kind with
  | .sym "=" => return set false (← parseExpr)
  | .sym "+=" => return set true (← parseExpr)
  | .sym "++" => return set false (.bin .add now (.int 1))
  | .sym "--" => return set false (.bin .sub now (.int 1))
  | .sym "<<" => expect "="; return set false (.bit .shl now (← parseExpr))
  | .sym ">>" => expect "="; return set false (.bit .shr now (← parseExpr))
  | .sym s => match assigning.lookup s with
    | some make => return set false (make now (← parseExpr))
    | none => failAt line s!"expected `=`, `+=`, `++`, `--` or `[` after `{n}`"
  | _ => failAt line s!"expected `=`, `+=`, `++`, `--` or `[` after `{n}`"

/-- A name for a variable that the source does not see, in a block of its own around `body`. It has
    no line number in it: that would change the code whenever a line is added above. -/
partial def hiddenIn (name : String) (body : List SStmt) : String :=
  let rec most (s : SStmt) : Nat := match s with
    | .decl _ x _ _ | .record _ x _ _ _ => if x.startsWith name then ((x.drop name.length).toNat?).getD 0 else 0
    | .ite _ a b _ => (a ++ b).foldl (fun n s => max n (most s)) 0
    | .while _ b _ _ | .pool b _ | .loop _ _ _ _ b _ => b.foldl (fun n s => max n (most s)) 0
    | _ => 0
  s!"{name}{body.foldl (fun n s => max n (most s)) 0 + 1}"

/-- Is what comes after it never reached? -/
partial def SStmt.endsThere : SStmt → Bool
  | .leave .. | .ret .. => true
  | .ite c a b _ => a.getLast?.any (·.endsThere) && (c matches .bool true || b.getLast?.any (·.endsThere))
  | .pool b _ => b.getLast?.any (·.endsThere)
  | _ => false

/-- Is there a `break` in it that would leave what is around it? -/
partial def SStmt.breaks : SStmt → Bool
  | .leave false _ => true
  | .ite _ a b _ => a.any (·.breaks) || b.any (·.breaks)
  | .pool b _ => b.any (·.breaks)
  | _ => false

/-- Does it go round for ever, unless it returns? -/
partial def SStmt.goesOn : SStmt → Bool
  | .while (.bool true) b _ _ => !b.any (·.breaks)
  | .ite (.bool true) a _ _ | .pool a _ => a.getLast?.any (·.goesOn)
  | _ => false

/-- Is there a `continue` in it for the loop around it? -/
partial def SStmt.stays : SStmt → Bool
  | .leave true _ => true
  | .ite _ a b _ => a.any (·.stays) || b.any (·.stays)
  | .pool b _ => b.any (·.stays)
  | _ => false

/-- With each such `continue` as a `break` that sets `on` first. -/
partial def SStmt.staying (on : String) : SStmt → List SStmt
  | .leave true l => [.setVar on false (.bool true) l, .leave false l]
  | .ite c a b l => [.ite c (a.flatMap (·.staying on)) (b.flatMap (·.staying on)) l]
  | .pool b l => [.pool (b.flatMap (·.staying on)) l]
  | s => [s]

/-- How many elements `x` has, whatever it is: see `FCtx.expr`. -/
def manyOf (x : String) : String := x ++ ".#"

mutual
/-- What follows `for`. Counting up from a literal to something is a loop that a kernel can have;
    any other is a `while` with a step. -/
partial def parseFor (line : Nat) : P SStmt := do
  -- `for (int x in @[1, 2])` gives the array a name
  if let open_ :: ⟨.ident type, l⟩ :: x :: ⟨.ident "in", l'⟩ :: ⟨.sym "@[", l''⟩ :: ts := (← get : List Tok) then
    let head : List Tok := [⟨.ident type, l⟩, x, ⟨.ident "in", l'⟩]
    set ((⟨.sym "@[", l''⟩ : Tok) :: ts)
    let .ident name := x.kind | failAt x.line "expected a loop variable"
    -- no loop inside it has a variable of the same name
    let xs := s!".these-{name}"
    let made ← parseMade type xs false line
    modify fun ts => open_ :: head ++ ⟨.ident xs, line⟩ :: ts
    return .ite (.bool true) (made ++ [← parseFor line]) [] line
  expect "("
  let ty ← peek
  let type := match ty.kind with | .ident n => n | _ => ""
  let value := typeNames.lookup type
  if (notHere.lookup type).isSome then discard <| typeNamed ty type "type"
  -- `for (Ball b in balls)`
  if type != "" && ((← get)[2]?.any (·.kind == .ident "in") || value.isNone && (← get)[1]?.any fun t => t.kind matches .ident _) then
    discard next
    let x ← ident "a loop variable"
    unless (← peek).kind == .ident "in" do
      failAt ty.line s!"a loop variable of type `{type}`: for the elements of an array, write `for ({type} {x} in …)`"
    discard next
    -- `in [text componentsSeparatedByString:@","]`: that gets a name first
    let made ← if ← isSym "[" then some <$> parseExpr else pure none
    let a ← if made.isSome then pure (x ++ "$all") else parseField (← ident "an array")
    expect ")"
    let i := s!".each.{a}.{x}"
    let first : SStmt := match value with
      | some t => .decl t x (.index a (.var i)) line
      | none => .record type x [if type == "WYVString" then .call a "#at:" [.var i] else .index a (.var i)] false line
    let loop : SStmt := .loop i 0 0 (.var (manyOf a)) (first :: (← parseBody)) line
    return match made with
      | none => loop
      | some e => .ite (.bool true) [.pointer type a e line, loop] [] line
  let start ← if ← isSym ";" then do discard next; pure []
    else if value.isSome then parseStmt
    else do let s ← commaList (parseStep line); expect ";"; pure s
  let test ← if ← isSym ";" then pure (.bool true) else parseExpr
  expect ";"
  let step ← if ← isSym ")" then pure [] else commaList (parseStep line)
  expect ")"
  let body ← parseBody
  if let ([.decl .u64 x (.int lo) _], [.setVar y false (.bin .add (.var y') (.int 1)) _]) := (start, step) then
    if x == y && x == y' then
      match test with
      | .cmp .lt (.var z) hi => if x == z then return .loop x lo 0 hi body line
      | .cmp .lt (.bin .add (.var z) (.int sub)) hi =>
        if x == z then
          unless lo + sub < 2 ^ 64 do failAt line "the loop condition overflows 64 bits"
          return .loop x lo sub hi body line
      | _ => pure ()
  return .ite (.bool true) (start ++ [.while test body step line]) [] line

/-- What a `for` does before it starts, or after each round. -/
partial def parseStep (line : Nat) : P SStmt := do
  if (← isSym "[") || (← get)[1]?.any (·.kind == .sym "(") then return .expr (← parseExpr) line
  parseChange line

/-- What follows `switch`. If each case ends with a `break`, or something else that leaves it, and has no
    other `break`, it is a chain of `if`s. -/
partial def parseSwitch (line : Nat) : P (List SStmt) := do
  let e ← parseCond
  expect "{"
  let rec cases : P (List (Nat × List SExpr × Bool × List SStmt)) := do
    if ← isSym "}" then discard next; return []
    let at_ := (← peek).line
    let mut labels : List SExpr := []
    let mut other := false
    repeat
      match (← peek).kind with
      | .ident "case" => discard next; labels := labels ++ [← parseLevel 2]; expect ":"
      | .ident "default" => discard next; expect ":"; other := true
      | _ => break
    if labels.isEmpty && !other then failAt at_ "expected `case …:` or `default:`"
    let body ← parseStmts (inSwitch := true)
    return (at_, labels, other, body) :: (← cases)
  let all ← cases
  if (all.filter (·.2.2.1)).length > 1 then failAt line "there are two `default`s"
  let mut seen : List String := []
  for (at_, labels, _) in all do
    for l in labels do
      let l := reprStr l
      if seen.contains l then failAt at_ "this case is already above, so it would never run"
      seen := l :: seen
  let bodies := all.map (·.2.2.2)
  let x := hiddenIn ".switch" bodies.flatten
  let test (labels : List SExpr) : SExpr :=
    let tests := labels.map fun l => SExpr.cmp .eq (.var x) l
    tests.tail.foldl (.logic false) (tests.headD (.bool false))
  let start : SStmt := .record "#same" x [e] false line
  -- a `break` at the end of a case says no more than that the next one does not follow
  let cut := bodies.map fun b => if b.getLast? matches some (.leave false _) then b.dropLast else b
  if cut.all (!·.any (·.breaks)) && bodies.dropLast.all (·.getLast?.any (·.endsThere)) then
    let arms := (all.zip cut).map fun ((_, labels, other, _), body) => (labels, other, body)
    let rest := ((arms.find? (·.2.1)).map (·.2.2)).getD []
    let chain := (arms.filter (!·.2.1)).foldr (fun (labels, _, body) rest => [SStmt.ite (test labels) body rest line]) rest
    return [.ite (.bool true) (start :: chain) [] line]
  -- else: at which case it starts, and if there is a `break` to leave it by, a loop that runs once
  let (go, once) := (hiddenIn ".go" bodies.flatten, hiddenIn ".once" bodies.flatten)
  let on := hiddenIn ".on" bodies.flatten
  let goTo (k : Nat) : SStmt := .setVar go false (.int k) line
  let numbered := all.zipIdx 1
  let other := ((numbered.find? (·.1.2.2.1)).map (·.2)).getD (all.length + 1)
  let find := (numbered.filter (!·.1.2.2.1)).foldr (fun ((_, labels, _, _), k) rest => [SStmt.ite (test labels) [goTo k] rest line]) [goTo other]
  let head := [start, .decl .i32 go (.int 0) line] ++ find
  if !bodies.any (·.any (·.breaks)) then
    let arms := (bodies.zipIdx 1).map fun (b, k) =>
      if k == all.length && all.any (·.2.2.1) then SStmt.ite (.bool true) b [] line else SStmt.ite (.cmp .le (.var go) (.int k)) b [] line
    return [.ite (.bool true) (head ++ arms) [] line]
  let stays := bodies.any (·.any (·.stays))
  let run := (bodies.zipIdx 1).map fun (b, k) => SStmt.ite (.cmp .le (.var go) (.int k)) (b.flatMap (·.staying on)) [] line
  return [.ite (.bool true) (head ++ [.decl .bool once (.bool true) line] ++
    (if stays then [.decl .bool on (.bool false) line] else []) ++
    [.while (.var once) (.setVar once false (.bool false) line :: run) [] line] ++
    if stays then [.ite (.var on) [.leave true line] [] line] else []) [] line]

partial def parseIf (line : Nat) : P SStmt := do
  let c ← parseCond
  let a ← parseBody
  if (← peek).kind != .ident "else" then return .ite c a [] line
  discard next
  return .ite c a (← parseBody) line

/-- What follows `WYVLog` or `WYVPrint`. The first ends the line. -/
partial def parseLog (name : String) (line : Nat) : P SStmt := do
  expect "("
  let t ← next
  let .string format := t.kind
    | failAt t.line s!"the format of `{name}` must be a literal, as it is read by the compiler; for a string, `{name}(@\"%@\", name)`"
  let args ← if ← isSym "," then do expect ","; commaList parseExpr else pure []
  expect ")"; expect ";"
  let pieces ← splitFormat t.line (if name == "WYVLog" then format ++ [10] else format)
  let wanted := (pieces.filter (· matches .inr _)).length
  unless wanted == args.length do
    failAt line s!"this format takes {wanted} value{if wanted == 1 then "" else "s"}, and {args.length} {if args.length == 1 then "is" else "are"} given"
  let mut left := args
  let mut parts : List (Piece × SExpr) := []
  for p in pieces do
    match p, left with
    | .inl text, _ => parts := parts ++ [(.text, .string text)]
    | .inr p, a :: rest => parts := parts ++ [(p, a)]; left := rest
    | .inr _, [] => pure ()
  return .log parts line

/-- `*x = e;`, after the type. -/
partial def parsePointer (type : String) (line : Nat) : P SStmt := do
  expect "*"
  let x ← ident "a name for the array"
  unless ← isSym "=" do failAt line s!"`{x}` needs an array to name: `[{arrayName}<{type}> arrayWithLength:n]`, or a call that returns one"
  expect "="
  let e ← parseExpr
  expect ";"
  return .pointer type x e line

/-- Statements up to a `}`, and that, too; in a `switch` up to the next case, or to the `}`. -/
partial def parseStmts (inSwitch : Bool := false) : P (List SStmt) := do
  let t ← peek
  match t.kind with
  | .sym "}" => if !inSwitch then discard next
                return []
  | .ident "case" | .ident "default" => if inSwitch then return [] else failAt t.line s!"{t.kind.show} outside a `switch`"
  | _ => return (← parseStmt) ++ (← parseStmts inSwitch)

/-- What an `if` or a loop is about: statements in braces, or a single one. -/
partial def parseBody : P (List SStmt) := do
  if ← isSym "{" then discard next; return ← parseStmts
  let t ← peek
  let s ← parseStmt
  if s.head?.any fun | .decl .. | .record .. | .records .. | .buffer .. | .pointer .. | .growing .. => true | _ => false then
    failAt t.line "a variable that is declared here is gone at once: put `{ … }` around what uses it"
  return s

/-- One statement. It may become several, or none. -/
partial def parseStmt : P (List SStmt) := do
  let t ← peek
  let s ← match t.kind with
    | .sym ";" => discard next; return []
    | .sym "{" => discard next; pure (.ite (.bool true) (← parseStmts) [] t.line)
    | .ident "switch" => discard next; return ← parseSwitch t.line
    | .ident "do" => do
      discard next
      let body ← parseBody
      let again := hiddenIn ".again" body
      unless (← next).kind == .ident "while" do failAt t.line "after `do { … }` comes `while (…);`"
      let c ← parseCond
      expect ";"
      pure (.ite (.bool true) [.decl .bool again (.bool true) t.line, .while (.var again) body [.setVar again false c t.line] t.line] [] t.line)
    | .ident "for" => discard next; parseFor t.line
    | .ident "if" => discard next; parseIf t.line
    | .ident "while" => do
      discard next
      let c ← parseCond
      pure (.while c (← parseBody) [] t.line)
    | .at "autoreleasepool" => do
      discard next
      expect "{"
      pure (.pool (← parseStmts) t.line)
    | .ident "break" => discard next; expect ";"; pure (.leave false t.line)
    | .ident "continue" => discard next; expect ";"; pure (.leave true t.line)
    | .ident "return" => do
      discard next
      if ← isSym ";" then expect ";"; pure (.ret none t.line)
      else
        let e ← parseExpr
        expect ";"
        pure (.ret (some e) t.line)
    | .ident n => do
      let saved ← get
      if let some ty := typeNames.lookup n then
        discard next
        if ← isSym "*" then return [(← parsePointer n t.line)]
        if ← isSym "(" then failAt t.line "a block cannot be kept in a variable: write it where it is passed"
        let x ← ident "a variable name"
        if ← isSym "[" then
          discard next
          let len ← parseExpr
          expect "]"
          expect ";"
          return [.buffer ty x len t.line]
        unless ← isSym "=" do failAt t.line s!"`{x}` needs an initial value"
        expect "="
        let mut all : List SStmt := [.decl ty x (← parseExpr) t.line]
        while ← isSym "," do
          discard next
          if ← isSym "*" then failAt t.line "declare each array by itself"
          let y ← ident "a variable name"
          unless ← isSym "=" do failAt t.line s!"`{y}` needs an initial value"
          expect "="
          all := all ++ [.decl ty y (← parseExpr) t.line]
        expect ";"
        return all
      if n == "WYVLog" || n == "WYVPrint" then
        discard next
        return [(← parseLog n t.line)]
      if n == arrayName then
        discard next
        let ty ← parseHolds
        if let ⟨.sym "*", _⟩ :: ⟨.ident x, _⟩ :: ⟨.sym "=", _⟩ :: ⟨.sym "@[", l⟩ :: ts := (← get : List Tok) then
          set ((⟨.sym "@[", l⟩ : Tok) :: ts)
          let made ← parseMade ty x false t.line
          expect ";"
          return made
        return [(← parsePointer ty t.line)]
      if n == constantName then
        discard next
        let ty ← parseHolds
        expect "*"
        let x ← ident "a name for the dictionary"
        expect "="
        unless ← isSym "@{" do failAt t.line s!"a `{constantName}` does not change once it is made, by `@\{@\"key\": value}`; there also is `{dictionaryName}`"
        let made ← parseMadeKeys ty x false t.line
        expect ";"
        return made
      if n == growingName then
        discard next
        let ty ← parseHolds
        expect "*"
        let x ← ident "a name for the array"
        expect "="
        if ← isSym "@[" then failAt t.line s!"`{x}` can change, and `@[…]` cannot: write `[@[…] mutableCopy]`"
        if (← get)[1]?.any (·.kind == .sym "@[") then
          let made ← parseMade ty x true t.line
          expect ";"
          return made
        if ty == "WYVString" && (← get)[1]?.any (·.kind != .ident growingName) then
          let e ← parseExpr
          expect ";"
          return [.pointer "mutable WYVString" x e t.line]
        expect "["
        let how := s!"`[{growingName}<{ty}> array]` or `arrayWithCapacity:n`"
        let m ← next
        unless m.kind == .ident growingName do failAt m.line s!"`{x}` needs {how}"
        let ty' ← parseHolds
        unless ty' == ty do failAt m.line s!"`{x}` holds `{ty}`, and this makes an array of `{ty'}`"
        let l ← ident how
        let room ← if l == "array" then pure (SExpr.int 8)
          else if l == "arrayWithCapacity" then do expect ":"; parseExpr
          else failAt m.line s!"expected {how}"
        expect "]"; expect ";"
        return [.growing ty x room t.line]
      if n == dictionaryName then
        discard next
        let ty ← parseHolds
        expect "*"
        let x ← ident "a name for the dictionary"
        expect "="
        if ← isSym "@{" then failAt t.line s!"`{x}` can change, and `@\{…}` cannot: write `[@\{…} mutableCopy]`"
        if (← get)[1]?.any (·.kind == .sym "@{") then
          let made ← parseMadeKeys ty x true t.line
          expect ";"
          return made
        expect "["
        let m ← next
        unless m.kind == .ident dictionaryName && (← parseHolds) == ty && (← ident "`dictionary`") == "dictionary" do
          failAt m.line s!"`{x}` needs `[{dictionaryName}<{ty}> dictionary]`"
        expect "]"; expect ";"
        return [.growing s!"dictionary {ty}" x (.int 0) t.line]
      if (← get)[1]?.any (·.kind == .sym "(") && !["NSLog", "printf"].contains n && !keywords.contains n && (notHere.lookup n).isNone then
        let e ← parseExpr
        expect ";"
        return [.expr e t.line]
      if n == "NSLog" || n == "printf" then failAt t.line s!"there is no `{n}` here; write `WYVLog(@\"…\", …)`, or `WYVPrint` to stay on the line"
      if (notHere.lookup n).isSome then discard <| typeNamed t n "type"
      if n == "else" then failAt t.line "an `else` without an `if`"
      if keywords.contains n then unsup t.line s!"a `{n}` statement"
      discard next
      if ← isSym "*" then return [(← parsePointer n t.line)]
      if let .ident x := (← peek).kind then
        discard next
        if keywords.contains x then failAt t.line s!"`{x}` is reserved; expected a variable name"
        if ← isSym "[" then
          expect "["
          let len ← parseExpr
          expect "]"; expect ";"
          return [.records n x len t.line]
        unless ← isSym "=" do failAt t.line s!"`{x}` needs an initial value"
        expect "="
        let list ← isSym "{"
        let e ← if list then do
            expect "{"
            let es ← commaList parseExpr
            expect "}"
            pure es
          else pure [← parseExpr]
        expect ";"
        return [.record n x e list t.line]
      set saved
      let e ← parseChange t.line
      expect ";"
      pure e
    | .sym "++" | .sym "--" => do
      let e ← parseChange t.line
      expect ";"
      pure e
    | .sym "[" => do
      let e ← parseExpr
      expect ";"
      pure (.expr e t.line)
    | k => failAt t.line s!"expected a statement, found {k.show}"
  return [s]
end

/-- `[self f]` in a `+` method calls one of the same interface. This is for the body that comes next. -/
def nameSelf (iface : String) : P Unit := do
  let mut depth := 1
  let mut out : Array Tok := #[]
  let mut rest ← get
  repeat
    let t :: ts := rest | break
    rest := ts
    let sent := t.kind == .ident "self" && out.back?.any (·.kind == .sym "[")
    out := out.push (if sent then { t with kind := .ident iface } else t)
    if t.kind == .sym "{" || t.kind == .sym "@{" then depth := depth + 1
    if t.kind == .sym "}" then
      depth := depth - 1
      if depth == 0 then break
  set (out.toList ++ rest)

partial def parseImpl (iface : String) : P (List (Sig × List SStmt)) := do
  let t ← peek
  match t.kind with
  | .at "end" => discard next; return []
  | .at n => failAt t.line s!"`@{n}` belongs on the @interface declaration"
  | _ =>
    let s ← parseSig {}
    expect "{"
    unless s.method do nameSelf iface
    let b ← parseStmts
    return (s, b) :: (← parseImpl iface)

/-- `m` with one more struct. -/
def Module.withStruct (m : Module) (n : String) (fs : List (String × GTy × Option String)) (line : Nat) (what : String) : P Module := do
  if fs.isEmpty then failAt line s!"the struct `{n}` has no {what}"
  if (fs.map (·.1)).eraseDups.length != fs.length then failAt line s!"duplicate field in `{n}`"
  if (typeNames.lookup n).isSome then failAt line s!"`{n}` is already a type"
  return { m with structs := m.structs ++ [(n, fs.map fun (f, t, _) => (f, t))], parts := m.parts ++ fs.filterMap fun (f, _, s) => s.map fun s => (n, f, s) }

partial def parseModule (m : Module := { ifaces := [], impls := [] }) : P Module := do
  let t ← next
  match t.kind with
  | .eof => return m
  | .at "layout" =>
    expect "("
    let how ← ident "`columns` or `rows`"
    unless how == "columns" || how == "rows" do failAt t.line s!"unknown layout `{how}` (expected `columns` or `rows`)"
    expect ")"
    let u ← peek
    unless u.kind == .at "interface" || u.kind == .ident "typedef" do failAt t.line "@layout goes before the @interface or the `typedef` of a struct"
    let known := m.structs.length
    let m' ← parseModule { m with columnar := if how == "columns" then m.columnar ++ [s!"#{known}"] else m.columnar }
    let some (name, _) := m'.structs[known]? | failAt t.line "@layout goes before the @interface or the `typedef` of a struct"
    return { m' with columnar := m'.columnar.map fun x => if x == s!"#{known}" then name else x }
  | .at "interface" =>
    let n ← ident "an interface name"
    if let some (_, l) := m.ifaces.lookup n then throw { msg := s!"duplicate @interface {n}", line := t.line, notes := [s!"the other is at {lineText l}"] }
    let struct ← if ← isSym ":" then do
        expect ":"
        let base ← ident "`WYVStruct`"
        unless base == "WYVStruct" do
          failAt t.line s!"`{base}` cannot be built on: there is no inheritance, only `WYVStruct` for a struct"
        if ← isSym "{" then
          failAt t.line s!"the fields of `{n}` are properties: `@property float x;` for each, or `typedef struct \{ float x; } {n};` if it has no methods"
        pure true
      else pure false
    let (sigs, fs) ← parseIface
    if !struct && !fs.isEmpty then failAt t.line s!"only a struct has properties: `@interface {n} : WYVStruct`"
    let m ← if struct then m.withStruct n fs t.line "properties" else pure m
    parseModule { m with ifaces := m.ifaces ++ [(n, sigs, t.line)] }
  | .at "implementation" =>
    let n ← ident "an implementation name"
    let defs ← parseImpl n
    parseModule { m with impls := m.impls ++ [(n, defs, t.line)] }
  | .ident "int" =>
    -- a method like any other to the rest of the compiler, on an interface of its own
    let name ← next
    unless name.kind == .ident "main" do
      failAt name.line "the one function outside an @implementation is `int main(void)`"
    expect "("
    if (← peek).kind == .ident "void" then discard next
    unless ← isSym ")" do unsup name.line "arguments of `main`"
    expect ")"; expect "{"
    let b ← parseStmts
    -- as in C, reaching the end of `main` is fine
    let b := if b.getLast? matches some (.ret ..) then b else b ++ [.ret (some (.int 0)) t.line]
    if let some (_, l) := m.ifaces.lookup programName then throw { msg := "there are two `main`s", line := t.line, notes := [s!"the other is at {lineText l}"] }
    let s : Sig := { selector := "main", first := "main", params := [], ret := some .i32, contracts := {}, line := t.line }
    parseModule { m with ifaces := m.ifaces ++ [(programName, [s], t.line)], impls := m.impls ++ [(programName, [(s, b)], t.line)] }
  | .ident "typedef" =>
    if (← peek).kind == .ident "struct" then
      discard next
      -- the name that C lets one put here is not needed
      unless ← isSym "{" do discard <| ident "`{`"
      expect "{"
      let fs ← parseFields
      let n ← ident "the name of the struct"
      expect ";"
      if let some (_, l) := m.ifaces.lookup n then throw { msg := s!"duplicate struct {n}", line := t.line, notes := [s!"the other is at {lineText l}"] }
      let m ← m.withStruct n fs t.line "fields"
      return ← parseModule { m with ifaces := m.ifaces ++ [(n, [], t.line)] }
    let how := "`typedef WYV_ENUM(int, Name) { NameFirst, NameSecond = 5 };`"
    unless (← next).kind == .ident "WYV_ENUM" do failAt t.line s!"only `struct` or an enumeration can follow `typedef`: {how}"
    expect "("
    unless (← next).kind == .ident "int" do failAt t.line s!"an enumeration is of `int`: {how}"
    expect ","
    -- by now this is another word for `int`: see `enumsOf`
    discard next
    expect ")"; expect "{"
    let mut n : Int := 0
    let mut all : List (String × SExpr) := []
    repeat
      if ← isSym "}" then break
      let at_ := (← peek).line
      let x ← ident "a name"
      if ← isSym "=" then
        discard next
        let minus ← isSym "-"
        if minus then discard next
        let .int v := (← next).kind | failAt at_ s!"`{x}` needs a whole number"
        n := if minus then -v else v
      unless -(2 ^ 31) ≤ n && n < 2 ^ 31 do failAt at_ s!"`{x}` does not fit `int`"
      if all.any (·.1 == x) || (m.consts.zip m.constsIn).any fun (c, k) => c.1 == x && k == at_ / fileLines then failAt at_ s!"`{x}` is already defined"
      all := all ++ [(x, if n < 0 then .neg (.int n.natAbs) else .int n.natAbs)]
      n := n + 1
      if ← isSym "," then discard next else break
    expect "}"; expect ";"
    if all.isEmpty then failAt t.line "this enumeration has no values"
    parseModule { m with consts := m.consts ++ all, constsIn := m.constsIn ++ all.map fun _ => t.line / fileLines }
  | .ident "const" =>
    let ty ← next
    let x ← ident "a name for the constant"
    if (m.consts.zip m.constsIn).any fun (c, k) => c.1 == x && k == t.line / fileLines then failAt t.line s!"`{x}` is already defined"
    expect "="
    let minus ← isSym "-"
    if minus then discard next
    let v ← next
    expect ";"
    let e ← match ty.kind, v.kind with
      | .ident "float", .float b => pure (if minus then SExpr.float (b ^^^ 0x80000000) else .float b)
      | .ident "double", .double b => pure (if minus then SExpr.double (b ^^^ 0x8000000000000000) else .double b)
      | .ident "WYVByte", .int n =>
        if n < 256 && !minus then pure (.int n) else failAt t.line s!"`{x}` does not fit `WYVByte`"
      | .ident "WYVInt64", .int n =>
        if n < 2 ^ 63 || (minus && n == 2 ^ 63) then pure (if minus then .neg (.int n) else .int n)
        else failAt t.line s!"`{x}` does not fit `WYVInt64`"
      | .ident "WYVUInt64", .int n => if minus then failAt t.line s!"`{x}` cannot be negative" else pure (.int n)
      | .ident "int", .int n =>
        if n < 2 ^ 31 || (minus && n == 2 ^ 31) then pure (if minus then .neg (.int n) else .int n)
        else failAt t.line s!"`{x}` does not fit `int`"
      | .ident "BOOL", .ident "YES" => pure (.bool true)
      | .ident "BOOL", .ident "NO" => pure (.bool false)
      | _, _ => failAt t.line "a constant needs a type and a literal of that type"
    parseModule { m with consts := m.consts ++ [(x, e)], constsIn := m.constsIn ++ [t.line / fileLines] }
  | .import _ => failAt t.line "an `#import` goes before everything else in a file"
  | .at "import" => failAt t.line "an `@import` goes before everything else in a file"
  | k => failAt t.line s!"expected @interface, @implementation or a constant, found {k.show}"

def tokensOf (src : String) (line : Nat) : Except Diag (Array Tok) :=
  lex src.toList line #[]

/-- The enumerations that are declared in it, each of which is another word for `int`. -/
def enumsOf : List Tok → List (String × Nat)
  | ⟨.ident "WYV_ENUM", _⟩ :: ⟨.sym "(", _⟩ :: ⟨.ident _, _⟩ :: ⟨.sym ",", _⟩ :: ⟨.ident n, line⟩ :: ts => (n, line) :: enumsOf ts
  | _ :: ts => enumsOf ts
  | [] => []

def parse (src : String) : Except Diag Module := do
  return (← parseModule.run (← tokensOf src 1).toList).1

end Wyve
