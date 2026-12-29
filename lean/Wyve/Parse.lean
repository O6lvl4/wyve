import Wyve.Cpu
import Std.Data.HashMap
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

/-- What may follow a whole number in C, `u`, `L`, `UL` or `ULL`, says how large it is there. Here the place it
    is used in does, so it is passed over. -/
def afterNumber (cs : List Char) : List Char :=
  let (word, rest) := cs.span isIdentChar
  if ["u", "l", "ul", "lu", "ll", "ull", "llu"].contains ((String.ofList word).toLower) then rest else cs

partial def lex (cs : List Char) (line : Nat) (acc : Array Tok) : Except Diag (Array Tok) :=
  let push (k : TokKind) (rest : List Char) : Except Diag (Array Tok) :=
    -- what it was called before the language's own names all began with `WYV`
    if k == .ident "usize" then .error { msg := "write `WYVUInteger` for `usize`", line } else
    match k, acc.back? with
    -- `@"a" @"b"` is `@"ab"`
    | .string b, some ⟨.string a, l⟩ => lex rest line (acc.pop.push ⟨.string (a ++ b), l⟩)
    | _, _ => lex rest line (acc.push ⟨k, line⟩)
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
    -- `#pragma mark - Drawing` is for an editor
    if word == "pragma".toList && ((r.dropWhile (· == ' ')).span isIdentChar).1 == "mark".toList then lex (r.dropWhile (· != '\n')) line acc else
    if word == "define".toList then .error { msg := "there is no `#define`: a number or a text with a name is `const int N = 3;`, and what takes arguments is a method", line } else
    if ["if", "ifdef", "ifndef", "else", "elif", "endif"].contains (String.ofList word) then .error { msg := s!"there is no `#{String.ofList word}`: all of a file is compiled, on every machine", line } else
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
    -- numbers are no objects, so `@1` and `@(n + 1)` are `1` and `(n + 1)`
    if n.head?.any Char.isDigit || n == "YES".toList || n == "NO".toList || r.head? == some '(' || r.head? == some '\'' then lex r line acc
    else if n.isEmpty then .error { msg := "expected directive name after `@`", line }
    else push (.at (String.ofList n)) r'
  | c :: r =>
    if c == ' ' || c == '\t' || c == '\r' then lex r line acc
    else if isIdentStart c then
      let (n, r') := cs.span isIdentChar
      push (.ident (String.ofList n)) r'
    else if c == '0' && (r.head? == some 'x' || r.head? == some 'X') then
      let (ds, r') := (r.drop 1).span fun c => c.isDigit || ('a' ≤ c && c ≤ 'f') || ('A' ≤ c && c ≤ 'F')
      let r' := afterNumber r'
      let (more, r') := r'.span isIdentChar
      let ds := ds ++ more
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
    else if c.isDigit || (c == '.' && (r.head?.map Char.isDigit).getD false) then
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
        let r3 := match r3 with | 'F' :: r4 => 'f' :: r4 | r3 => if dot || hasExp then r3 else afterNumber r3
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
          else if whole.length > 1 && c == '0' then
            if whole.any (· > '7') then .error { msg := s!"`{String.ofList whole}` begins with 0, so it is an octal number, and those have no 8 and no 9", line } else
            let n := whole.foldl (fun n c => n * 8 + (c.toNat - '0'.toNat)) 0
            if n < 2 ^ 64 then push (.int n) r3 else .error { msg := "octal literal does not fit a 64-bit value", line }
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

/-- What a piece of a format takes: text, or `%@`, `%d`, `%zu`, `%x`, `%.2f`, `%c`. -/
inductive Piece
  | text | string | integer | size | real (places : Nat) | byte | hex (upper : Bool)
  /-- `%-5d`: in so many places. The flags are 1 for `-`, 2 for `0`, 4 for `+` and 8 for a space -/
  | wide (p : Piece) (width flags : Nat)
  deriving Repr, Inhabited, DecidableEq

def Piece.show : Piece → String
  | .text => "text" | .string => "%@" | .integer => "%d" | .size => "%zu" | .real n => s!"%.{n}f" | .byte => "%c" | .hex up => if up then "%X" else "%x"
  | .wide p w f =>
    let on (bit : Nat) (c : String) := if f / bit % 2 == 1 then c else ""
    s!"%{on 1 "-"}{on 4 "+"}{on 8 " "}{on 2 "0"}{if w == 0 then "" else toString w}{p.show.drop 1}"

/-- Without its width. -/
def Piece.plain : Piece → Piece
  | .wide p _ _ => p.plain
  | p => p

/-- The flags as `WYVOutput pad:` has them: 16 is for what has no sign, whatever it begins with. -/
def Piece.flags : Piece → Nat
  | .wide p _ f => match p.plain with | .size => f % 4 | .hex _ | .byte => f % 4 + 16 | _ => f
  | _ => 0

/-- The array that grows. -/
def growingName : String := "WYVMutableArray"
/-- From strings to numbers. It is a `growing` of the type `dictionary T`, until `Wyve.Dictionary`. -/
def dictionaryName : String := "WYVMutableDictionary"
/-- What a dictionary of strings holds, by a name that no program can write: see `Boxed.lean`. -/
def boxName : String := "$text"
def boxField : String := "$is"
def arrayName : String := "WYVArray"
/-- One that does not change once it is made. -/
def constantName : String := "WYVDictionary"

/-- The room of an array that starts with `n` zeros in it. -/
def zerosName : String := "#zeros"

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
  /-- `int *x = [WYVMutableArray<int> arrayWithLength:n];`, or from a call that returns one -/
  | pointer (type x : String) (e : SExpr) (line : Nat)
  /-- `WYVMutableArray<int> *x = [WYVMutableArray<int> arrayWithCapacity:n];`. If `room` is `zeros n`, it has `n` of them.
  With the type `fixed` it says that `x` does not change from here on. -/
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
  /-- the pointers with `@align(64)`, which stands with the parameter -/
  aligns : List (String × Nat) := []
  airborne : Bool := false
  accel : Option Accel := none
  threads : Nat := 1
  peak : Option Goal := none
  /-- `@fp(reassoc)`: see `Reassoc.lean` -/
  reassoc : Bool := false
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
  /-- the parameters written with `const`, which are values -/
  fixed : List String := []
  /-- it is not in the `@interface`, so only its own file can call it -/
  isPrivate : Bool := false
  deriving Repr, Inhabited

/-- `- moveBy:`. The types are not part of it. -/
def Sig.shown (s : Sig) : String := s!"{if s.method then "-" else "+"} {s.selector}"

/-- The same method, as far as Objective-C is concerned. -/
def Sig.isSame (a b : Sig) : Bool := a.method == b.method && a.selector == b.selector

/-- The start of a label for what is made from a method: its versions with a block, and the blocks in
    it. A `$` follows, which is not in it, so no method's stem is the start of another's. -/
def Sig.stem (s : Sig) : String :=
  s!"{if s.method then "_" else ""}{(s.selector.replace "_" "_1").replace ":" "_"}"

/-- `const int x = value;`, or a name of an enumeration. `Wyve.Constants` works its value out. -/
structure Constant where
  name : String
  /-- `none` for a string -/
  type : Option GTy
  value : SExpr
  line : Nat
  deriving Repr

structure Module where
  ifaces : List (String × List Sig × Nat)
  impls : List (String × List (Sig × List SStmt) × Nat)
  /-- `@interface Ball ()`, whose methods are for its own file, and `@interface Ball (Moves)`, whose are for all;
      `Module.conform` puts them with the others -/
  extensions : List (String × List Sig × Nat) := []
  /-- the constants as written -/
  defs : List Constant := []
  /-- and as literals, once they are worked out -/
  consts : List (String × SExpr) := []
  structs : List (String × Fields) := []
  /-- what the CPU has that is compiled for, by the names of `@available` -/
  here : List String := []
  /-- the fields that are structs: in which, which, and of what type. As written, `structs` has a `u8` for
      each; `Module.settle` puts their fields there instead. -/
  parts : List (String × String × String) := []
  /-- the fields that are strings: in which struct, and which. `Module.settle` moves them here from `parts`. -/
  texts : List (String × String) := []
  /-- the fields that are arrays: in which struct, which, and of what, with a `+` before it for those that change. As those. -/
  lists : List (String × String × String) := []
  /-- of the structs that have some inside: where each field starts, and the size -/
  layouts : List (String × List Nat × Nat) := []
  /-- the properties that are `readonly`: of which struct, and which. See `Own.lean` -/
  readonly : List (String × String) := []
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

def failNoting {α} (line : Nat) (msg : String) (notes : List String) : P α := throw { msg, line, notes }

def TokKind.show : TokKind → String
  | .at n => s!"`@{n}`" | .ident n => s!"`{n}`" | .int n => s!"`{n}`"
  | .import _ => "`#import`" | .string _ => "a string" | .double _ => "double literal" | .float _ => "float literal" | .sym s => s!"`{s}`" | .eof => "end of file"

def expect (s : String) : P Unit := do
  let t ← next
  unless t.kind == .sym s do failAt t.line s!"expected `{s}`, found {t.kind.show}"

def isSym (s : String) : P Bool := do return (← peek).kind == .sym s

def keywords : List String :=
  ["for", "return", "const", "void", "float", "double", "char", "long", "WYVByte", "WYVInt64", "WYVUInt64", "int", "BOOL", "YES", "NO", "if", "else", "while", "shuffle", "break", "continue",
   "goto"]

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

/-- The widest that `%5d` can ask for. -/
def maxWidth : Nat := 999

/-- The most places `%.Nf` can ask for. -/
def maxPlaces : Nat := 20

/-- `{1, 2}` in the braces of a struct, whose type is not known yet, and `.x = 1`. -/
def bracesName : String := "#braces"
def namedField : String := "#field "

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
    let flags := (r.takeWhile fun b => "-0+ ".toList.contains (ch b)).map ch
    let wide := ((r.drop flags.length).takeWhile fun b => (ch b).isDigit).map ch
    let before := flags.length + wide.length
    let r' := r.drop before
    let spec := String.ofList ((r'.take 3).map ch)
    let digits := ((r'.drop 1).takeWhile fun b => (ch b).isDigit).map ch
    let kinds : List (String × Piece) := [("d", .integer), ("i", .integer), ("ld", .integer), ("li", .integer), ("lld", .integer), ("lli", .integer),
      ("zu", .size), ("lu", .size), ("llu", .size), ("c", .byte), ("f", .real 6),
      ("x", .hex false), ("lx", .hex false), ("llx", .hex false), ("zx", .hex false), ("X", .hex true), ("lX", .hex true), ("llX", .hex true), ("zX", .hex true)]
    let one : Option (Piece × Nat) ←
      if let some (k, p) := kinds.find? fun k => spec.startsWith k.1 then pure (some (p, k.length))
      else if spec.startsWith "." && !digits.isEmpty && ((r'.drop (1 + digits.length)).head?.map ch) == some 'f' then do
        let n := digitsVal digits
        if n > maxPlaces then failAt line s!"`%.{n}f`: at most {maxPlaces} places"
        pure (some (.real n, digits.length + 2))
      else pure none
    let found : Option Piece × Nat ← match one with
      | some (p, n) =>
        if before == 0 then pure (some p, n) else do
        let width := digitsVal wide
        if width > maxWidth then failAt line s!"a number is at most {maxWidth} wide in a format, and this asks for {width}"
        let on (c : Char) (bit : Nat) := if flags.contains c then bit else 0
        pure (some (.wide p width (on '-' 1 + on '0' 2 + on '+' 4 + on ' ' 8)), before + n)
      | none => if before == 0 && spec.startsWith "%" then pure (none, 1) else if before == 0 && spec.startsWith "@" then pure (some .string, 1) else
        let spec := String.ofList ((r.take 6).map ch)
        failAt line s!"unknown `%{(spec.toList.takeWhile fun c => c.isAlphanum || c == '.' || c == '-' || c == '+' || c == '#') |> String.ofList}` in a format; there are `%@` for a string, `%d`, `%zu` for a `WYVUInteger`, `%x`, `%f`, `%.2f`, `%c` for a `WYVByte`, and `%%`"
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

def pieceKey : Piece → String
  | .string => "s" | .integer => "d" | .size => "u" | .byte => "c" | .real n => s!"f{n}" | .text => "x"
  | .hex up => if up then "H" else "h"
  | .wide p w f => s!"w{w}p{f}{pieceKey p}"

/-- `pieceKey` read back. -/
def pieceOf (key : List Char) : Piece := match key with
  | 's' :: _ => .string | 'd' :: _ => .integer | 'u' :: _ => .size | 'c' :: _ => .byte
  | 'H' :: _ => .hex true | 'h' :: _ => .hex false
  | 'w' :: r =>
    let (w, r) := r.span (·.isDigit)
    let (f, r) := (r.drop 1).span (·.isDigit)
    .wide (match r with | 'f' :: n => .real (digitsVal n) | 'd' :: _ => .integer | 'u' :: _ => .size | 'c' :: _ => .byte | 'H' :: _ => .hex true | _ => .hex false) (digitsVal w) (digitsVal f)
  | _ :: r => .real (digitsVal r)
  | [] => .text

/-- What a function of `WYVFormat` makes, as the start of its name: `s_x3a20_u` is `%@: %zu`. -/
def formatKey (ps : List (Sum (List (BitVec 8)) Piece)) : String :=
  let hex (b : BitVec 8) := String.ofList ((Nat.toDigits 16 (b.toNat + 256)).drop 1)
  "_".intercalate <| ps.map fun
    | .inl text => "x" ++ String.join (text.map hex)
    | .inr p => pieceKey p

/-- `formatKey` read back. -/
def formatOf (key : String) : List (Sum (List (BitVec 8)) Piece) :=
  let rec bytes : List Char → List (BitVec 8)
    | a :: b :: r => BitVec.ofNat 8 (("0123456789abcdef".toList.idxOf a) * 16 + "0123456789abcdef".toList.idxOf b) :: bytes r
    | _ => []
  (key.splitOn "_").map fun k => match k.toList with
    | 'x' :: r => .inl (bytes r)
    | [] => .inl []
    | k => .inr (pieceOf k)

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

/-- The language's own words, and what the compiler calls them. No program can have a type of its own by one of these. -/
def coreWords : List (String × String) :=
  [("String", "WYVString"), ("Array", "WYVArray"), ("MutableArray", "WYVMutableArray"), ("Dictionary", "WYVDictionary"),
   ("MutableDictionary", "WYVMutableDictionary"), ("Integer", "WYVInteger"), ("UInteger", "WYVUInteger"), ("Int32", "WYVInt32"),
   ("Int64", "WYVInt64"), ("UInt64", "WYVUInt64"), ("Byte", "WYVByte"), ("Struct", "WYVStruct"), ("Log", "WYVLog"), ("Print", "WYVPrint")]

/-- Interfaces that come with the language. A type of the program by the same name goes before them. -/
def helperWords : List (String × String) :=
  [("File", "WYVFile"), ("Input", "WYVInput"), ("ProcessInfo", "WYVProcessInfo"), ("Bits", "WYVBits"), ("Math", "WYVMath")]

/-- A message with the names as programs have them: `WYVString` inside of the compiler is `String`. What C sees, like
    `WYVArray_int` and `WYVPool`, keeps its name. -/
def asWritten (text : String) : String :=
  let words := coreWords ++ helperWords
  let (out, word) := text.toList.foldl (init := (([], []) : List String × List Char)) fun (out, word) c =>
    if c.isAlphanum || c == '_' then (out, c :: word) else (c.toString :: said words word :: out, [])
  String.join (said words word :: out).reverse
where said (words : List (String × String)) (w : List Char) : String :=
  let w := String.ofList w.reverse
  ((words.find? (·.2 == w)).map (·.1)).getD w

/-- Names for whole numbers that stand for another, as `NSUInteger` does in Objective-C: `WYVUInteger` and `WYVInteger`
    are as wide as an address, and `WYVInt32` is what `int` is on every machine. So far an address has 64 bits
    everywhere, and the proofs rest on that. -/
def otherNames : List (String × String) :=
  [("WYVUInteger", "WYVUInt64"), ("WYVInteger", "WYVInt64"), ("WYVInt32", "int")]

/-- The names of the value types. -/
def typeNames : List (String × GTy) :=
  [("int", .i32), ("WYVUInt64", .u64), ("float", .f32), ("double", .f64),
   ("WYVByte", .u8), ("WYVInt64", .i64), ("BOOL", .bool)]

/-- C's names for types whose size or sign C leaves open, and what to write instead. -/
def notHere : List (String × String) :=
  [("char", "`WYVByte`, 0 to 255"), ("long", "`WYVInt64`, 64 bits everywhere"), ("short", "`int`"), ("unsigned", "`WYVUInteger`"), ("size_t", "`WYVUInteger`")]

def typeNamed (t : Tok) (n : String) (what : String) : P GTy :=
  match typeNames.lookup n with
  | some ty => return ty
  | none => if n == "bool" || n == "_Bool" then failAt t.line s!"write `BOOL` for `{n}`" else
  match notHere.lookup n with
  | some other => failAt t.line s!"`{n}` differs between machines in C; write {other}"
  | none => unsup t.line s!"{what} `{n}`"

/-- In `WYVDictionary<WYVString *, int> *` the first, which is always the same and may be left out. -/
def parseKeyType : P Unit := do
  if let ⟨.ident "WYVString", _⟩ :: ⟨.sym ",", _⟩ :: _ := (← get : List Tok) then discard next; discard next

/-- `WYVArray<int> *` between the `<` and `>` of an array is `[int]`: see `Rows.lean`. -/
def parseRowType : P (Option String) := do
  let ⟨.ident n, l⟩ :: ⟨.sym "<", _⟩ :: ts := (← get : List Tok) | return none
  if n == dictionaryName || n == constantName then unsup l "an array of dictionaries"
  unless n == arrayName || n == growingName do return none
  set ts
  let t ← next
  let .ident ty := t.kind | failAt t.line "expected what the arrays hold"
  if (← isSym "<") then unsup l "an array of arrays of arrays"
  if (notHere.lookup ty).isSome then discard <| typeNamed t ty "type"
  expect ">"; expect "*"
  if n == growingName && ty == "WYVString" then unsup l "an array of arrays of strings that can grow themselves"
  return some (if n == growingName then s!"[+{ty}]" else s!"[{ty}]")

/-- What stands between `<` and `>` after the name of a container. -/
def parseHeld (keys : Bool := false) : P String := do
  expect "<"
  if keys then parseKeyType
  if let some ty ← parseRowType then
    if keys then unsup (← peek).line "a dictionary of arrays"
    expect ">"
    return ty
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
def parseBlockType (ret : String) (named : Bool := false) : P Ty := do
  let line := (← peek).line
  expect "("; expect "^"
  if named then discard <| ident "a name for the type"
  else if let .ident x := (← peek).kind then failAt line s!"the name comes after the type: `({ret} (^)(…)){x}`"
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
      let ty ← parseHeld (keys := n == dictionaryName)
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
    return .value ty
  | k => failAt t.line s!"expected a type, found {k.show}"

def parseParam : P (Param × Bool) := do
  expect "("
  let t ← peek
  match t.kind with
  | .at "noalias" => failAt t.line "write `restrict` for `@noalias`, after the `*` as in C: `(float *restrict)x`"
  | .at "align" => failAt t.line "`@align` goes before the method, as `@bounds` does: `@align(x: 64)`"
  | .at n => unsup t.line s!"parameter qualifier `@{n}`"
  | _ => pure ()
  let ty ← parseType
  let noalias := (← peek).kind == .ident "restrict"
  if noalias then discard next
  let isFixed := t.kind == .ident "const" && ty.elem.isNone && !(ty matches .record ..)
  expect ")"
  if noalias && !(ty.elem.isSome || ty matches .record _ true _) then failAt t.line "`restrict` applies to pointers only"
  return (⟨← ident "a parameter name", ty, noalias⟩, isFixed)

partial def parseParts : P (List (String × Param × Bool)) := do
  match (← peek).kind with
  | .ident _ | .sym ":" =>
    -- as in Objective-C, all labels but the first can be left out: `+ (int)from:(int)a :(int)b`
    let l ← if ← isSym ":" then pure "" else label
    expect ":"
    let p ← parseParam
    return (l, p) :: (← parseParts)
  | _ => return []

/-- `<int>`, after the name of a kind of array. -/
def parseHolds (keys : Bool := false) : P String := do
  expect "<"
  if keys then parseKeyType
  if let some ty ← parseRowType then
    if keys then unsup (← peek).line "a dictionary of arrays"
    expect ">"
    return ty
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
      let held ← parseHolds
      if held.startsWith "[" then unsup t.line "a method that returns an array of arrays (it can take one to put them in)"
      let ty ← typeNamed t held "element type"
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
  let params := parts.map (·.2.1)
  if (params.map (·.name)).eraseDups.length != params.length then
    failAt line "duplicate parameter name"
  for (x, n) in contracts.aligns do
    unless [4, 8, 16, 32, 64, 128, 256, 512, 1024, 2048, 4096].contains n do failAt line "@align takes a power of two, from 4 to 4096"
    unless params.any fun p => p.name == x && p.ty.elem.isSome do failAt line s!"@align applies to arrays only, and `{x}` is no parameter that is one"
  return { method, selector := if parts.isEmpty then name else String.join (parts.map (·.1 ++ ":")), first, params, ret, gives, givesString, givesStruct, line
           contracts
           fixed := parts.filterMap fun (_, p, isFixed) => if isFixed then some p.name else none }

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
  | "align" => parseContracts { c with aligns := ← parsePairs t.line name (nat "a number of bytes") }
  | "limit" => parseContracts { c with limits := ← parsePairs t.line name (nat "a number") }
  | "fp" => do
    expect "("
    let what ← ident "`reassoc`"
    unless what == "reassoc" do unsup t.line s!"@fp({what})"
    expect ")"
    parseContracts { c with reassoc := true }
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
    let mut scan := Accel.scan
    if name == "scan" then
      if ← isSym "," then
        expect ","
        let a ← ident "`near`"
        -- `order` is for the strings' own methods, and so is not offered
        unless a == "near" || a == "order" do failAt t.line s!"unknown argument `{a}` of @scan (expected `near`)"
        scan := if a == "near" then .near else .order
    expect ")"
    if c.accel.isSome then failAt t.line "@outer, @transpose, @product and @scan exclude each other"
    parseContracts { c with accel := some (if name == "outer" then .outer else if name == "scan" then scan else if name == "product" then .product else .transpose) }
  | n => unsup t.line s!"contract `@{n}`"

/-- `float x, y;` -/
def parseFieldLine : P (List (String × GTy × Option String)) := do
  let t ← peek
  if ← isSym "*" then unsup t.line "a pointer in a struct"
  let ty ← match (← next).kind with
    | .ident n =>
      if n == dictionaryName || n == constantName then unsup t.line s!"a `{n}` in a struct"
      -- see `Texts.lean`, too
      if n == arrayName || n == growingName then
        let of_ ← parseHolds
        if of_ == "WYVString" || of_.startsWith "[" then unsup t.line "an array of strings or arrays in a struct"
        expect "*"
        let names ← commaList (ident "a field name")
        expect ";"
        return names.map (·, GTy.u64, some (if n == growingName then s!"[+{of_}]" else s!"[{of_}]"))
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

/-- `@property (nonatomic) float x, y;`, and whether it is `readonly`. -/
def parseProperty : P (List (String × GTy × Option String) × Bool) := do
  discard next
  let mut locked := false
  if ← isSym "(" then
    expect "("
    let mut held : Option (Nat × String) := none
    for a in ← commaList next do
      match a.kind with
      -- as is right for an `NSString *`; what a string holds never changes, so there is nothing to do for it
      | .ident "copy" => held := held <|> some (a.line, "copy")
      | .ident "strong" => held := held <|> some (a.line, "strong")
      -- what they say is so anyway: a struct is a value, and has no locks
      | .ident "nonatomic" | .ident "assign" | .ident "readwrite" | .ident "nonnull" | .ident "nullable" => pure ()
      | .ident "readonly" => locked := true
      | .ident n => failAt a.line s!"`{n}` has no meaning here: a struct is a value, so nothing is retained, copied or locked"
      | k => failAt a.line s!"expected an attribute of the property, found {k.show}"
    expect ")"
    if let some (line, n) := held then
      unless (← peek).kind == .ident "WYVString" || (← peek).kind == .ident arrayName || (← peek).kind == .ident growingName do failAt line s!"`{n}` has no meaning here: a struct is a value, so nothing is retained, copied or locked"
  return (← parseFieldLine, locked)

/-- `.x`, or `.x.y`, if there is one. -/
partial def parseField (a : String) : P String := do
  if ← isSym "." then
    expect "."
    parseField s!"{a}.{← ident "a field name"}"
  else return a

/-- In `a ? #same : b` what `a` was. -/
def theSame := "#same"

mutual
/-- What follows `xs[i]`: more subscripts, if it has more than one length. See `Grid.lean`. -/
partial def parseMore (i : SExpr) : P SExpr := do
  unless ← isSym "[" do return i
  discard next
  let j ← parseExpr
  expect "]"
  match i with
  | .call "#at" n is => parseMore (.call "#at" n (is ++ [j]))
  | i => parseMore (.call "#at" "" [i, j])

/-- What a struct is made of, up to the `}`: values in their order, `.x = 1` for one by its name, and braces for a
    struct inside. `Surface.lean` makes one value for each field of it. -/
partial def parseBraces : P (List SExpr) := parseListed "}" do
  if ← isSym "{" then discard next; return .call bracesName "#make" (← parseBraces)
  if ← isSym "." then
    discard next
    let f ← ident "a field name"
    expect "="
    let e ← if ← isSym "{" then do discard next; pure (SExpr.call bracesName "#make" (← parseBraces)) else parseExpr
    return .call (namedField ++ f) "#make" [e]
  parseExpr

/-- As in C, loosest first: `||`, `&&`, `|`, `^`, `&`, `==`, `<`, `<<`, `+`, `*`. -/
partial def parseExpr : P SExpr := do
  let c ← parseLevel 0
  if ← isSym "?" then
    discard next
    -- `a ?: b` is `a ? a : b`, but works `a` out once
    let a ← if ← isSym ":" then pure (.var theSame) else parseExpr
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
  if (← isSym "++") || (← isSym "--") then
    failAt (← peek).line s!"`{(← peek).kind.show.replace "`" ""}` inside of an expression: give it a line of its own, so that it is plain what comes first"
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
  | .sym "++" | .sym "--" => failAt t.line s!"{t.kind.show} inside of an expression: give it a line of its own, so that it is plain what comes first"
  | .sym "&" => failAt t.line "nothing here has an address that can be taken with `&`: a method returns what it makes, a struct if that is more than one value"
  | .ident "sizeof" => failAt t.line "there is no `sizeof`: nothing here is counted in bytes, and an array knows its `count`"
  | .int n => discard next; return .int n
  | .float b => discard next; return .float b
  | .double b => discard next; return .double b
  | .string b => discard next; return .string b
  | .sym "[" =>
    discard next
    let literal ← if let ⟨.sym "[", _⟩ :: ⟨.ident type, _⟩ :: ⟨.ident "alloc", _⟩ :: ⟨.sym "]", _⟩ :: ts := ← get then
        -- `[[Ball alloc] initWithX:3]`: a struct of zeros, which the method then fills
        set ts
        let t ← peek
        unless (match t.kind with | .ident f => f.startsWith "init" | _ => false) do failAt t.line s!"after `[{type} alloc]` comes an `init`"
        pure (some (SExpr.call type "#make" []))
      else match (← peek).kind with
      | .string b => discard next; pure (some (SExpr.string b))
      -- `[[a trimmed] intValue]`
      | .sym "[" | .sym "@[" => some <$> parseUnary
      | .sym "(" => some <$> parseUnary
      | _ => pure none
    let head ← if literal.isSome then pure "" else match (← peek).kind with
      | .ident "WYVArray" => do
        discard next
        if (← peek).kind == .ident "arrayWithLength" then
          failAt t.line s!"an `{arrayName}` does not change, so nothing could fill one of zeros: write `[{growingName} arrayWithLength:n]`"
        let ty ← parseHolds
        let l ← peek
        let how := s!"`[{growingName}<{ty}> arrayWithLength:n]`"
        if l.kind == .ident "arrayWithLength" then failAt l.line s!"an `{arrayName}` does not change, so nothing could fill one of zeros: write {how}"
        failAt l.line s!"expected `@[…]`, or {how}"
      -- `[WYVMutableArray<int> array]`, as a row
      | .ident "WYVMutableArray" => do
        discard next
        let ty ← if ← isSym "<" then some <$> parseHolds (keys := false) else pure none
        let l ← peek
        if l.kind == .ident "arrayWithLength" then
          let some ty := ty | failAt l.line s!"an array of what? `[{growingName}<int> arrayWithLength:n]` says it"
          discard next
          expect ":"
          let n ← parseExpr
          expect "]"
          return .call ty "alloc:" [n]
        pure growingName
      | .ident n => if (typeNames.lookup n).isSome then discard next; pure n else parseField (← ident "an interface or a struct")
      | _ => ident "an interface or a struct"
    let to : Option SExpr ← if ← isSym "[" then do
        expect "["
        let i ← parseExpr
        expect "]"
        let i ← parseMore i
        pure (some (.index (← parseField head) i))
      else pure literal
    -- `[ball energy]`, or `[ball moveBy:dt]`
    let first ← label
    if first == "alloc" then
      let of := if head.isEmpty then "int" else head
      if (typeNames.lookup of).isNone then failAt t.line s!"`[{of} alloc]` goes with an `init`: `[[{of} alloc] init]`"
      failAt t.line s!"nothing is allocated by itself here: a pool holds arrays, and `[{growingName}<{of}> arrayWithLength:n]` makes one"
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
    if head == "super" && selector != "init" then failAt t.line "there is no inheritance, so all that `super` has is `init`"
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
      return .call type "#make" (← parseBraces)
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
      let e ← parseMore e
      let y ← parseField x
      if y != x then if ← isSym "[" then
        discard next
        let i ← parseExpr
        expect "]"
        let inside ← parseField ""
        let there : SExpr := .send (.index y e) "#character:" [i]
        return if inside.isEmpty then there else .send there inside []
      return .index y e
    let y ← parseField x
    -- a character of a string in a struct
    if y != x then if ← isSym "[" then
      discard next
      let e ← parseExpr
      expect "]"
      return .index (← parseField y) e
    return .var y
  -- a row of an array of arrays; anywhere else `Rows.lean` asks for a name
  | .sym "@[" => discard next; return .call "#list" "" (← parseListed "]" parseExpr)
  | .at "available" => failNoting t.line "`@available` is the whole condition of an `if`, as in Objective-C" ["`if (@available(znver4)) { … }`"]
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
  if ← isSym "=" then failAt (← peek).line "`=` gives a variable a value; `==` compares"
  expect ")"
  return c

/-- `while (1)` is `while (YES)`. What else is a number is told from its type, in `FCtx.asked`. -/
def SExpr.asked : SExpr → SExpr | .int n => .bool (n != 0) | e => e

/-- What a variable is at first if nothing is said. In C that is anything; here it is always this. -/
def blankOf : GTy → SExpr | .f32 => .float 0 | .f64 => .double 0 | .bool => .bool false | _ => .int 0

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
  if changes || type == "WYVString" || type.startsWith "[" then
    return .growing type x (.int (max 8 es.length)) line :: add ++ if changes then [] else [.growing "frozen" x (.int 0) line]
  return .pointer type x (.call type "alloc:" [.int es.length]) line ::
    es.zipIdx.map (fun (e, i) => SStmt.assign x (.int i) false e line) ++ [.growing "fixed" x (.int 0) line]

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

/-- What comes after a `=`: `b = c = 3` sets those that are named, the last one first, and is what `b` is then. -/
partial def parseChained (line : Nat) : P (List SStmt × SExpr) := do
  let to ← parseExpr
  let .sym how := (← peek).kind | return ([], to)
  unless how == "=" || how == "+=" || (assigning.lookup how).isSome do return ([], to)
  let rec simple : SExpr → Bool | .int _ | .var _ => true | .bin _ a b => simple a && simple b | .call "#at" _ [a, b] => simple a && simple b | _ => false
  discard next
  let work (e : SExpr) : SExpr := match assigning.lookup how with | some make => make to e | none => e
  match to with
  | .var x => let (first, e) ← parseChained line; return (first ++ [.setVar x (how == "+=") (work e) line], to)
  | .index a i =>
    unless simple i do failAt line "this subscript would be worked out twice: put it in a variable first"
    let (first, e) ← parseChained line; return (first ++ [.assign a i (how == "+=") (work e) line], to)
  | _ => failAt line "only a variable, a field or an element can be given a value"

/-- The subscripts of `ps[i].xs[j]`, where it is changed. -/
def insideName : String := "#inside"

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
      pure (some (← parseMore ix))
    else pure none
  let n ← parseField n
  -- `p.xs[i] = …`; whether that can be is known once the types are
  let (n, ix) ← if n.contains '.' && (← isSym "[") then do
      discard next
      let i ← parseExpr
      expect "]"
      pure (← parseField n, some (match ix with | some first => .call insideName "" [first, i] | none => i))
    else pure (n, ix)
  let set (add : Bool) (e : SExpr) : SStmt := match ix with | some i => .assign n i add e line | none => .setVar n add e line
  let now : SExpr := match ix with
    | some (.call "#inside" _ [i, j]) => .send (.index n i) "#character:" [j]
    | some i => .index n i | none => .var n
  let t ← next
  match t.kind with
  | .sym "=" =>
    let (first, e) ← parseChained line
    return if first.isEmpty then set false e else .ite (.bool true) (first ++ [set false e]) [] line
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
  -- `for (int x in @[1, 2])` gives the array a name, and so does `for (int x in [T f])`
  if let open_ :: ⟨.ident type, l⟩ :: x :: ⟨.ident "in", l'⟩ :: ⟨.sym bracket, l''⟩ :: ts := (← get : List Tok) then if bracket == "@[" || bracket == "[" then
    let head : List Tok := [⟨.ident type, l⟩, x, ⟨.ident "in", l'⟩]
    set ((⟨.sym bracket, l''⟩ : Tok) :: ts)
    let .ident name := x.kind | failAt x.line "expected a loop variable"
    -- no loop inside it has a variable of the same name
    let xs := s!".these-{name}"
    let made ← if bracket == "@[" then parseMade type xs false line
      else pure [SStmt.pointer (if type == "WYVString" then "mutable WYVString" else type) xs (← parseExpr) line]
    modify fun ts => open_ :: head ++ ⟨.ident xs, line⟩ :: ts
    return .ite (.bool true) (made ++ [← parseFor line]) [] line
  -- `for (int x in rows[i])`
  if let open_ :: ⟨.ident type, l⟩ :: x :: ⟨.ident "in", l'⟩ :: a@⟨.ident _, _⟩ :: b@⟨.sym "[", _⟩ :: ts := (← get : List Tok) then
    let .ident name := x.kind | failAt x.line "expected a loop variable"
    set (a :: b :: ts)
    let xs := s!".these-{name}"
    let made := SStmt.pointer type xs (← parseExpr) line
    modify fun ts => open_ :: ⟨.ident type, l⟩ :: x :: ⟨.ident "in", l'⟩ :: ⟨.ident xs, line⟩ :: ts
    return .ite (.bool true) [made, ← parseFor line] [] line
  expect "("
  let ty ← peek
  let type := match ty.kind with | .ident n => n | _ => ""
  -- `for (WYVArray<int> *row in rows)`
  if type == arrayName || type == growingName then
    discard next
    let ty ← parseHolds
    expect "*"
    let x ← ident "a loop variable"
    unless (← peek).kind == .ident "in" do failAt line s!"for the rows of an array, write `for ({type}<{ty}> *{x} in …)`"
    discard next
    let a ← ident "an array"
    expect ")"
    let i := s!".each.{a}.{x}"
    return .loop i 0 0 (.var (manyOf a)) (.pointer (if type == growingName then "mutable " ++ ty else ty) x (.index a (.var i)) line :: (← parseBody)) line
  let value := typeNames.lookup type
  if (notHere.lookup type).isSome then discard <| typeNamed ty type "type"
  -- `for (Ball b in balls)`
  if type != "" && ((← get)[2]?.any (·.kind == .ident "in") || value.isNone && (← get)[1]?.any fun t => t.kind matches .ident _) then
    discard next
    let x ← ident "a loop variable"
    unless (← peek).kind == .ident "in" do
      failAt ty.line s!"a loop variable of type `{type}`: for the elements of an array, write `for ({type} {x} in …)`"
    discard next
    let a ← parseField (← ident "an array")
    expect ")"
    let i := s!".each.{a}.{x}"
    let first : SStmt := match value with
      | some t => .decl t x (.index a (.var i)) line
      | none => .record type x [if type == "WYVString" then .call a "#at:" [.var i] else .index a (.var i)] false line
    return .loop i 0 0 (.var (manyOf a)) (first :: (← parseBody)) line
  let start ← if ← isSym ";" then do discard next; pure []
    else if value.isSome then parseStmt
    else do let s ← commaList (parseStep line); expect ";"; pure s
  let test ← if ← isSym ";" then pure (.bool true) else SExpr.asked <$> parseExpr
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
  -- `if (@available(znver4))`: see `Available.lean`
  match (← get : List Tok) with
  | ⟨.sym "(", _⟩ :: ts@(⟨.at "available", _⟩ :: _) => set ts; return ← parseAvailable false
  | ⟨.sym "(", _⟩ :: ⟨.sym "!", _⟩ :: ts@(⟨.at "available", _⟩ :: _) => set ts; return ← parseAvailable true
  | _ => pure ()
  -- `if (self = [super init])`, also with one more pair of brackets
  let (first, c) ← match (← get : List Tok) with
    | ⟨.sym "(", _⟩ :: ⟨.sym "(", _⟩ :: ts@(⟨.ident "self", _⟩ :: ⟨.sym "=", _⟩ :: _) => set ts; let s ← parseChange line; expect ")"; expect ")"; pure ([s], SExpr.var "self")
    | ⟨.sym "(", _⟩ :: ts@(⟨.ident "self", _⟩ :: ⟨.sym "=", _⟩ :: _) => set ts; let s ← parseChange line; expect ")"; pure ([s], SExpr.var "self")
    | _ => pure ([], (← parseCond).asked)
  if !first.isEmpty then
    let a ← parseBody
    let b ← if (← peek).kind == .ident "else" then discard next; parseBody else pure []
    return .ite (.bool true) (first ++ [.ite c a b line]) [] line
  let a ← parseBody
  if (← peek).kind != .ident "else" then return .ite c a [] line
  discard next
  return .ite c a (← parseBody) line

/-- From `@available` on, with `!` before it if `not`. -/
partial def parseAvailable (not : Bool) : P SStmt := do
  let t ← next
  expect "("
  let mut names := []
  let mut tested := false
  let example_ := ["for instance `if (@available(znver4, avx512f)) { … } else { … }`"]
  if ← isSym ")" then failNoting t.line "`@available` needs a CPU, or something that some have" example_
  repeat
    let n ← peek
    if ← isSym "*" then
      failNoting n.line "`@available` takes no `*` here" ["in Objective-C it says that the condition holds on every system that is not named; here it holds only on the CPUs that are, and `else` is for all others"]
    let x ← ident "the name of a CPU, or of something that some have"
    if x == "tested" then tested := true
    else if (cpuNames.lookup x).isSome then names := names ++ [x]
    else if ["macOS", "iOS", "watchOS", "tvOS", "visionOS", "macosx", "ios", "macos"].contains x then
      failNoting n.line s!"`@available` asks for a CPU here, and not for a version of {x}" example_
    else failNoting n.line s!"no CPU is called `{x}` here" [s!"there is {", ".intercalate (cpuNames.map (·.1))}"]
    if ← isSym ")" then break
    expect ","
  expect ")"
  if names.isEmpty then failNoting t.line "`@available` needs a CPU, or something that some have" example_
  unless ← isSym ")" do failNoting t.line "`@available` is the whole condition of its `if`, as in Objective-C" ["put the other condition into an `if` of its own"]
  expect ")"
  let c := SExpr.call "#available" (if tested then "tested" else "") (names.map .var)
  let a ← parseBody
  let b ← if (← peek).kind == .ident "else" then discard next; parseBody else pure []
  return if not then .ite c b a t.line else .ite c a b t.line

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
  unless ← isSym "=" do failAt line s!"`{x}` needs an array to name: `[{growingName}<{type}> arrayWithLength:n]`, or a call that returns one"
  expect "="
  let e ← parseExpr
  if (typeNames.lookup type).isNone then
    if (match e with | .send (.call t "#make" _) _ _ | .call t "new" [] => t == type | _ => false) then
      failAt line s!"`{x}` is the `{type}` itself, and not where one is: write `{type} {x} = …`"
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

/-- The rows of `x`, up to the `}`, and how many: `inner` are the lengths inside of each, `at_` where this is. -/
partial def parseRows (type : String) (value : Bool) (x : String) (line : Nat) (inner at_ : List SExpr) : P (List SStmt × Nat) := do
  let mut out : List SStmt := []
  let mut n := 0
  repeat
    if ← isSym "}" then break
    let here := at_ ++ [SExpr.int n]
    if inner.isEmpty then
      let e ← if value then parseExpr else parseElement type
      out := out ++ [.assign x (.call "#at" "" here) false e line]
    else
      unless ← isSym "{" do failAt (← peek).line s!"put each row of `{x}` in braces of its own"
      discard next
      out := out ++ (← parseRows type value x line (inner.drop 1) here).1
    n := n + 1
    if ← isSym "," then discard next else break
  expect "}"
  return (out, n)

/-- What follows the type of a variable: names, each with what it is at first, or an array of so many. -/
partial def parseNames (type : String) (value : Option GTy) (line : Nat) : P (List SStmt) := do
  if ← isSym "*" then failAt line "declare each array by itself"
  let x ← ident "a variable name"
  let one ← if ← isSym "[" then do
      discard next
      let at_ ← peek
      let len ← if ← isSym "]" then pure none else some <$> parseExpr
      expect "]"
      let mut inner : List SExpr := []
      while ← isSym "[" do
        discard next
        inner := inner ++ [← parseExpr]
        expect "]"
      if !inner.isEmpty then
        let (set, rows) ← if ← isSym "=" then do
            discard next; expect "{"
            -- `{0}` says that all of it is zero, which it is
            if let ⟨.int 0, _⟩ :: ts@(⟨.sym "}", _⟩ :: _) := ← get then set (ts.drop 1); pure ([], 0)
            else parseRows type value.isSome x line inner []
          else pure ([], 0)
        if len.isNone && rows == 0 then failAt line s!"`{x}` needs all of its lengths, or what is in it"
        let all := SExpr.call "#grid" "" (len.getD (.int rows) :: inner)
        return ← rest ((match value with | some t => SStmt.buffer t x all line | none => .records type x all line) :: set)
      let es ← if ← isSym "=" then do
          discard next; expect "{"
          some <$> parseListed "}" (if value.isSome then parseExpr else parseElement type)
        else pure none
      let many := (es.getD []).length
      if len.isNone && many == 0 then failAt line s!"`{x}` needs a length, `{x}[4]`, or what is in it"
      if let some (.int n) := len then if many > n then failAt at_.line s!"`{x}` has room for {n}, and this gives {many}"
      let len := len.getD (.int many)
      let array : SStmt := match value with | some t => .buffer t x len line | none => .records type x len line
      pure (array :: (es.getD []).zipIdx.map fun (e, i) => .assign x (.int i) false e line)
    else do
      if (← isSym ";") || (← isSym ",") then return ← rest (match value with
        | some t => [.decl t x (blankOf t) line]
        | none => if type == "WYVString" then [.record type x [.string []] false line] else [.record type x [] true line])
      unless ← isSym "=" do failAt line s!"expected `=`, `,` or `;` after `{x}`"
      discard next
      match value with
      | some t => let (first, e) ← parseChained line; pure (first ++ [.decl t x e line])
      | none =>
        let list ← isSym "{"
        if !list then let (first, e) ← parseChained line; return ← rest (first ++ [.record type x [e] false line])
        discard next
        pure [.record type x (← parseBraces) true line]
  rest one
where rest (one : List SStmt) : P (List SStmt) := do
  if ← isSym "," then
    discard next
    -- `WYVString *a = …, *b = …;`: the first `*` is passed over by then
    if type == "WYVString" then if ← isSym "*" then discard next
    return one ++ (← parseNames type value line)
  expect ";"
  return one

/-- A struct in an array: its type need not be written again, `{1, 2}`. -/
partial def parseElement (type : String) : P SExpr := do
  unless ← isSym "{" do return ← parseExpr
  discard next
  return .call type "#make" (← parseBraces)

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
      let c := (← parseCond).asked
      -- it is kept in a `BOOL`, and may be a number
      let c := if c matches .cmp .. | .logic .. | .not _ | .bool _ then c else .cond c (.bool true) (.bool false)
      expect ";"
      pure (.ite (.bool true) [.decl .bool again (.bool true) t.line, .while (.var again) body [.setVar again false c t.line] t.line] [] t.line)
    | .ident "for" => discard next; parseFor t.line
    | .ident "if" => discard next; parseIf t.line
    | .ident "while" => do
      discard next
      let c := (← parseCond).asked
      pure (.while c (← parseBody) [] t.line)
    | .at "autoreleasepool" => do
      discard next
      expect "{"
      pure (.pool (← parseStmts) t.line)
    | .ident "break" => discard next; expect ";"; pure (.leave false t.line)
    | .ident "continue" => discard next; expect ";"; pure (.leave true t.line)
    -- `const int x = 1;`: declared like any other, and then nothing changes it
    | .ident "const" => do
      discard next
      let ahead : List Tok ← get
      let s ← parseStmt
      for x in s.filterMap fun | .decl _ x _ _ | .record _ x _ _ _ => some x | _ => none do
        if (ahead.dropWhile (·.kind != .ident x)).tail.head?.any (·.kind != .sym "=") then failAt t.line s!"`{x}` is `const`, and needs a value: nothing can give it one later"
      let names := s.filterMap fun | .decl _ x _ _ | .record _ x _ _ _ | .buffer _ x _ _ | .records _ x _ _ | .pointer _ x _ _ => some x | _ => none
      if names.isEmpty || s.any (fun | .growing t .. => t != "fixed" | _ => false) then failAt t.line "after `const` comes a variable with its type"
      return s ++ names.map fun x => SStmt.growing "fixed" x (.int 0) t.line
    | .ident "static" => do
      discard next
      unless (← peek).kind == .ident "const" do failAt t.line "a `static` variable that changes is not there: pass what is to be kept"
      return ← parseStmt
    | .ident "return" => do
      discard next
      if ← isSym ";" then expect ";"; pure (.ret none t.line)
      else
        let e ← parseExpr
        expect ";"
        pure (.ret (some e) t.line)
    | .ident "__auto_type" => do
      discard next
      let x ← ident "a variable name"
      expect "="
      let e ← parseExpr
      expect ";"
      pure (.record "#auto" x [e] false t.line)
    | .ident n => do
      let saved ← get
      -- `int (^add)(int, int) = ^(int a, int b) { … };`, or with the name last, as a `typedef` leaves it
      if let _ :: open_@⟨.sym "(", _⟩ :: hat@⟨.sym "^", _⟩ :: ⟨k, l⟩ :: ts := saved then
        let name : Option String := match k with | .ident x => some x | _ => none
        if name.isSome || k == .sym ")" then
          set (open_ :: hat :: if name.isSome then ts else ⟨k, l⟩ :: ts)
          let ty ← parseBlockType n
          let x ← match name with | some x => pure x | none => ident "a name for the block"
          let .record type _ _ := ty | failAt t.line "expected the type of a block"
          unless ← isSym "=" do failAt t.line s!"`{x}` needs its block here: `= ^(…) \{ … }`"
          discard next
          let e ← parseExpr
          unless e matches .block .. | .var _ do failAt t.line s!"`{x}` needs a block, `^(…) \{ … }`"
          expect ";"
          return [.record type x [e] false t.line]
      if let some ty := typeNames.lookup n then
        discard next
        if ← isSym "*" then return [(← parsePointer n t.line)]
        if ← isSym "(" then failAt t.line "a block cannot be kept in a variable: write it where it is passed"
        return ← parseNames n (some ty) t.line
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
        let s ← parsePointer ty t.line
        -- a row, and an array of strings, are looked after by the passes for those
        if ty == "WYVString" || ty.startsWith "[" then return [s]
        return s :: match s with | .pointer _ x _ l => [.growing "fixed" x (.int 0) l] | _ => []
      if n == constantName then
        discard next
        let ty ← parseHolds (keys := true)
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
        if ← isSym ";" then failAt t.line s!"`{x}` needs an array: `= [{growingName} array]`"
        expect "="
        if ← isSym "@[" then failAt t.line s!"`{x}` can change, and `@[…]` cannot: write `[@[…] mutableCopy]`"
        if (← get)[1]?.any (·.kind == .sym "@[") then
          let made ← parseMade ty x true t.line
          expect ";"
          return made
        -- `= rows[i]`, or `= [xs mutableCopy]`
        let made := match (← get : List Tok) with
          | ⟨.sym "[", _⟩ :: ⟨.ident n, _⟩ :: _ | ⟨.sym "[", _⟩ :: ⟨.sym "[", _⟩ :: ⟨.ident n, _⟩ :: _ => n == growingName
          | _ => false
        if !made && !ty.startsWith "[" then
          let e ← parseExpr
          expect ";"
          return [.pointer ("mutable " ++ ty) x e t.line]
        expect "["
        let how := s!"`[{growingName}<{ty}> array]` or `arrayWithCapacity:n`"
        -- `[[WYVMutableArray alloc] init]` is `[WYVMutableArray array]`
        let twice ← isSym "["
        if twice then discard next
        let m ← next
        unless m.kind == .ident growingName do failAt m.line s!"`{x}` needs {how}"
        let ty' ← if ← isSym "<" then parseHolds else pure ty
        unless ty' == ty do failAt m.line s!"`{x}` holds `{ty}`, and this makes an array of `{ty'}`"
        if twice then
          unless (← ident how) == "alloc" do failAt m.line s!"expected {how}"
          expect "]"
        let l ← ident how
        let room ← if l == (if twice then "init" else "array") || !twice && l == "new" then pure (SExpr.int 8)
          else if l == (if twice then "initWithCapacity" else "arrayWithCapacity") then do expect ":"; parseExpr
          else if l == (if twice then "initWithLength" else "arrayWithLength") then do
            if ty == "WYVString" || ty.startsWith "[" then unsup t.line s!"an array of `{ty}` that starts with a length"
            expect ":"
            pure (.call zerosName "" [← parseExpr])
          else failAt m.line s!"expected {how}"
        expect "]"; expect ";"
        return [.growing ty x room t.line]
      if n == dictionaryName then
        discard next
        let ty ← parseHolds (keys := true)
        expect "*"
        let x ← ident "a name for the dictionary"
        expect "="
        if ← isSym "@{" then failAt t.line s!"`{x}` can change, and `@\{…}` cannot: write `[@\{…} mutableCopy]`"
        if (← get)[1]?.any (·.kind == .sym "@{") then
          let made ← parseMadeKeys ty x true t.line
          expect ";"
          return made
        expect "["
        let twice ← isSym "["
        if twice then discard next
        let m ← next
        let same ← if m.kind != .ident dictionaryName then pure false else if ← isSym "<" then pure ((← parseHolds (keys := true)) == ty) else pure true
        let made ← if !same then pure "" else ident "`dictionary`"
        let made ← if twice && made == "alloc" then do expect "]"; pure ((← ident "`init`") == "init") else pure (!twice && ["dictionary", "new"].contains made)
        unless made do failAt m.line s!"`{x}` needs `[{dictionaryName}<{ty}> dictionary]`"
        expect "]"; expect ";"
        return [.growing s!"dictionary {ty}" x (.int 0) t.line]
      if (← get)[1]?.any (·.kind == .sym "(") && !["NSLog", "printf"].contains n && !keywords.contains n && (notHere.lookup n).isNone then
        let e ← parseExpr
        expect ";"
        return [.expr e t.line]
      if n == "NSLog" || n == "printf" then failAt t.line s!"there is no `{n}` here; write `WYVLog(@\"…\", …)`, or `WYVPrint` to stay on the line"
      if (notHere.lookup n).isSome then discard <| typeNamed t n "type"
      if n == "else" then failAt t.line "an `else` without an `if`"
      if n == "goto" then failAt t.line "there is no `goto`: `break`, `continue` and `return` leave what they are in"
      if keywords.contains n then unsup t.line s!"a `{n}` statement"
      discard next
      if ← isSym "*" then return [(← parsePointer n t.line)]
      if (← peek).kind matches .ident _ then return ← parseNames n none t.line
      set saved
      -- `a = 1, b = 2;` are two statements
      let all ← commaList (parseChange t.line)
      expect ";"
      return all
    | .sym "++" | .sym "--" => do
      let e ← parseChange t.line
      expect ";"
      pure e
    | .sym "[" => do
      let e ← parseExpr
      expect ";"
      pure (.expr e t.line)
    | .at "try" | .at "throw" | .at "catch" | .at "finally" => failAt t.line "there are no exceptions: a method returns what went wrong, and what must not happen stops the program"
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

/-- `m` with one more struct. -/
def Module.withStruct (m : Module) (n : String) (fs : List (String × GTy × Option String)) (line : Nat) (what : String) : P Module := do
  if fs.isEmpty then failAt line s!"the struct `{n}` has no {what}"
  if (fs.map (·.1)).eraseDups.length != fs.length then failAt line s!"duplicate field in `{n}`"
  if (typeNames.lookup n).isSome then failAt line s!"`{n}` is already a type"
  return { m with structs := m.structs ++ [(n, fs.map fun (f, t, _) => (f, t))], parts := m.parts ++ fs.filterMap fun (f, _, s) => s.map fun s => (n, f, s) }

/-- `m` with one more constant. -/
def Module.withConstant (m : Module) (c : Constant) : P Module := do
  if m.defs.any fun d => d.name == c.name && d.line / fileLines == c.line / fileLines then failAt c.line s!"`{c.name}` is already defined"
  return { m with defs := m.defs ++ [c] }

/-- `const int x = 1, y = 2;`. As in C, `static` may be there too, and the type come first. -/
partial def parseConstants (m : Module) : P Module := do
  let line := (← peek).line
  let mut isConst := false
  let mut found : Option (Option GTy) := none
  repeat
    let t ← peek
    let .ident n := t.kind | break
    if n == "const" then isConst := true
    else if n == "static" then pure ()
    else if found.isSome then break
    else
      if n == "WYVString" then found := some none
      else
        if (typeNames.lookup n).isNone && (notHere.lookup n).isNone && n != "bool" && n != "_Bool" then failAt t.line s!"a constant is a number, a `BOOL` or a `WYVString`, and `{n}` is none of these"
        found := some (some (← typeNamed t n "constant of type"))
    discard next
  let some type := found | failAt line s!"expected the type of a constant, found {(← peek).kind.show}"
  let rec names (m : Module) : P Module := do
    let at_ := (← peek).line
    let x ← ident "a name for the constant"
    if ← isSym "(" then failAt at_ s!"a function belongs to an @implementation: `+ (int){x}:(int)n`"
    unless isConst do failAt at_ s!"a variable outside of methods is not there, only a constant: `const int {x} = 1;`"
    if ← isSym "[" then failAt at_ "an array cannot be a constant; one that is declared in a method can be `const`"
    expect "="
    let m ← m.withConstant ⟨x, type, ← parseExpr, at_⟩
    if ← isSym "," then discard next; names m
    else expect ";"; return m
  names m

/-- `{ A, B = 5, C }`, of an enumeration. -/
def parseEnum (m : Module) (line : Nat) : P Module := do
  expect "{"
  let mut m := m
  let mut before : Option String := none
  repeat
    if ← isSym "}" then break
    let at_ := (← peek).line
    let x ← ident "a name"
    let v ← if ← isSym "=" then discard next; parseExpr
      else pure (match before with | some b => .bin .add (.var b) (.int 1) | none => .int 0)
    m ← m.withConstant ⟨x, some .i32, v, at_⟩
    before := some x
    if ← isSym "," then discard next else break
  expect "}"
  if before.isNone then failAt line "this enumeration has no values"
  return m

/-- What follows `enum`: a name that C lets one put there, and what it is made of, if they are there. -/
def parseEnumHead : P Unit := do
  if let .ident _ := (← peek).kind then discard next
  if ← isSym ":" then
    discard next
    let t ← next
    unless t.kind == .ident "int" do failAt t.line "an enumeration is of `int`"

/-- What comes after `typedef`. -/
def parseTypedef (m : Module) (line : Nat) : P Module := do
  let t ← next
  let how := "`typedef enum : int { NameFirst, NameSecond = 5 } Name;`"
  match t.kind with
  | .ident "struct" =>
    -- the name that C lets one put here is not needed
    unless ← isSym "{" do discard <| ident "`{`"
    expect "{"
    let fs ← parseFields
    let n ← ident "the name of the struct"
    expect ";"
    if let some (_, l) := m.ifaces.lookup n then throw { msg := s!"duplicate struct {n}", line, notes := [s!"the other is at {lineText l}"] }
    let m ← m.withStruct n fs line "fields"
    return { m with ifaces := m.ifaces ++ [(n, [], line)] }
  | .ident "enum" =>
    parseEnumHead
    let m ← parseEnum m line
    -- by now its name is another word for `int`: see `enumsOf`
    if ← isSym ";" then failAt line "this enumeration has no name after its `}`"
    discard next
    expect ";"
    return m
  | .ident "NS_ENUM" => failAt line s!"there is no `NS_ENUM`: write {how}"
  | .ident n =>
    -- another name for a type, which is gone by now where it is used: see `aliasesOf`
    if (notHere.lookup n).isSome || n == "bool" || n == "_Bool" then discard <| typeNamed t n "type"
    if ← isSym "(" then discard <| parseBlockType n (named := true)
    else
      if (← isSym "*") || (← isSym "<") then unsup line "another name for a pointer"
      discard <| ident "a name for the type"
    expect ";"
    return m
  | k => failAt line s!"expected a type, found {k.show}"

/-- What can be at the top of a file and between methods; `none` if it is something else. -/
def parseDeclaration (m : Module) : P (Option Module) := do
  let t ← peek
  match t.kind with
  | .sym ";" => discard next; return some m
  | .at "class" =>
    -- an interface can be used before it is declared, so this says nothing new
    discard next
    discard <| commaList (ident "the name of an interface")
    expect ";"
    return some m
  | .ident "typedef" => discard next; return some (← parseTypedef m t.line)
  | .ident "enum" =>
    discard next
    parseEnumHead
    let m ← parseEnum m t.line
    expect ";"
    return some m
  | .ident n =>
    if n == "const" || n == "static" then return some (← parseConstants m)
    let after := ((← get).drop 1).headD t
    if ((typeNames.lookup n).isSome || n == "WYVString") && !(after.kind == .ident "main" || after.kind == .sym "(") then return some (← parseConstants m)
    return none
  | _ => return none

/-- The methods up to `@end`, and the properties among them. -/
partial def parseIface (m : Module) : P (Module × List Sig × List (String × GTy × Option String)) := do
  if let some m ← parseDeclaration m then return ← parseIface m
  if (← peek).kind == .at "property" then
    let (ps, locked) ← parseProperty
    -- of the struct that is not known here: `parseModule` puts its name in
    let m := if locked then { m with readonly := m.readonly ++ ps.map fun (f, _) => ("", f) } else m
    let (m, ss, more) ← parseIface m
    return (m, ss, ps ++ more)
  let c ← parseContracts {}
  let t ← peek
  if t.kind == .at "end" then
    unless c.seen.isEmpty do failAt t.line "contract without a kernel declaration"
    discard next
    return (m, [], [])
  let s ← parseSig c
  expect ";"
  let (m, ss, ps) ← parseIface m
  return (m, s :: ss, ps)

partial def parseImpl (m : Module) (iface : String) : P (Module × List (Sig × List SStmt)) := do
  if let some m ← parseDeclaration m then return ← parseImpl m iface
  let t ← peek
  match t.kind with
  | .at "end" => discard next; return (m, [])
  | .at "synthesize" =>
    -- says what is so anyway
    discard next
    for (x, own) in ← commaList (do let x ← ident "a property"; pure (x, ← if ← isSym "=" then do discard next; some <$> ident "a name" else pure none)) do
      if own.any (· != "_" ++ x) then failAt t.line s!"the methods of `{iface}` know `{x}` as `_{x}`, and by no other name"
      if let some fs := m.structs.lookup iface then unless fs.any (·.1 == x) do failAt t.line s!"`{iface}` has no property `{x}`"
    expect ";"
    parseImpl m iface
  | .at n => failAt t.line s!"`@{n}` belongs on the @interface declaration"
  | _ =>
    let s ← parseSig {}
    expect "{"
    unless s.method do nameSelf iface
    let b ← parseStmts
    let (m, more) ← parseImpl m iface
    return (m, (s, b) :: more)

partial def parseModule (m : Module := { ifaces := [], impls := [] }) : P Module := do
  if let some m ← parseDeclaration m then return ← parseModule m
  let t ← next
  match t.kind with
  | .eof => return m
  | .at "layout" =>
    expect "("
    let how ← ident "`columns` or `rows`"
    unless how == "columns" || how == "rows" do failAt t.line s!"unknown layout `{how}` (expected `columns` or `rows`)"
    expect ")"
    -- the next one is the struct that this is about
    let name : Option String ← match (← get : List Tok).map Tok.kind with
      | .at "interface" :: .ident n :: .sym ":" :: _ => pure (some n)
      | .ident "typedef" :: .ident "struct" :: _ => pure none
      | _ => failAt t.line "@layout goes before the @interface or the `typedef` of a struct"
    if how == "rows" then return ← parseModule m
    match name with
    | some n => parseModule { m with columnar := m.columnar ++ [n] }
    | none =>
      let known := m.structs.length
      let some m ← parseDeclaration m | failAt t.line "@layout goes before the @interface or the `typedef` of a struct"
      parseModule { m with columnar := m.columnar ++ (m.structs.drop known).map (·.1) }
  | .at "interface" =>
    let n ← ident "an interface name"
    if ← isSym "(" then
      discard next
      let category := !(← isSym ")")
      if category then discard <| ident "the name of the category"
      expect ")"
      let (m, sigs, fs) ← parseIface m
      unless fs.isEmpty do failAt t.line s!"the properties of `{n}` belong in the first @interface, as they say how large it is"
      return ← parseModule { m with extensions := m.extensions ++ [(n, if category then sigs else sigs.map ({ · with isPrivate := true }), t.line)] }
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
    let (m, sigs, fs) ← parseIface m
    if !struct && !fs.isEmpty then failAt t.line s!"only a struct has properties: `@interface {n} : WYVStruct`"
    let m := { m with readonly := m.readonly.map fun (s, f) => (if s == "" then n else s, f) }
    let m ← if struct then m.withStruct n fs t.line "properties" else pure m
    parseModule { m with ifaces := m.ifaces ++ [(n, sigs, t.line)] }
  | .at "implementation" =>
    let n ← ident "an implementation name"
    if ← isSym "(" then
      discard next
      discard <| ident "the name of the category"
      expect ")"
    let (m, defs) ← parseImpl m n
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
  | .import _ => failAt t.line "an `#import` goes before everything else in a file"
  | .at "import" => failAt t.line "an `@import` goes before everything else in a file"
  | .at "protocol" => failAt t.line "there is no `@protocol`: which method a call runs is known when compiling, so there is nothing for it to say"
  | .ident "extern" => failAt t.line "there is no `extern`: what another file has comes with `#import \"file.wyv\"`"
  | .ident "struct" => failAt t.line "a struct is written `typedef struct { … } Name;`, and then goes by its name alone"
  | k => failAt t.line s!"expected @interface, @implementation or a constant, found {k.show}"

/-- A string is written `WYVString *s`, as `NSString *s` is in Objective-C, and `WYVString s` means the same: what it holds
    is where its bytes are and how many. So the `*` after that name says nothing more, and `WYVString *const s` is `const WYVString s`.
    As the name is a type, no product begins with it. -/
def withoutStar : Array Tok × Bool → Tok → Array Tok × Bool
  | (ts, starred), t => match ts.back? with
    | some s =>
      if s.kind != .ident "WYVString" then (ts.push t, false)
      else if t.kind == .sym "*" && !starred then (ts, true)
      else if t.kind == .ident "const" && starred then ((ts.pop.push t).push s, true)
      else (ts.push t, false)
    | none => (ts.push t, false)

/-- `instancetype` is the type whose methods these are, and so is the `id` that an `init` returned in older code. Whether a name
    may be `nil` goes without saying, as none can. -/
def plainer (ts : Array Tok) : Array Tok := Id.run do
  let mut out : Array Tok := #[]
  let mut here := ""
  for h : i in [0:ts.size] do
    let t := ts[i]'(Membership.get_elem_helper h rfl)
    let ahead (k : Nat) : TokKind := (ts[i + k]?.map (·.kind)).getD .eof
    let behind (k : Nat) : TokKind := if k ≤ out.size then (out[out.size - k]?.map (·.kind)).getD .eof else .eof
    let .ident n := t.kind | out := out.push t; continue
    if behind 1 == .at "interface" || behind 1 == .at "implementation" then here := n
    if ["_Nonnull", "_Nullable", "__nonnull", "__nullable"].contains n then continue
    if (n == "nonnull" || n == "nullable") && behind 1 == .sym "(" && (ahead 1 matches .ident _) then continue
    let returned := (n == "instancetype" || n == "id") && !here.isEmpty && behind 1 == .sym "(" && ahead 1 == .sym ")" &&
      (behind 2 == .sym "-" || behind 2 == .sym "+" && n == "instancetype") && (n == "instancetype" || (match ahead 2 with | .ident f => f.startsWith "init" | _ => false))
    out := out.push (if returned then { t with kind := .ident here } else t)
  return out

/-- With other words for a type made one, and without what says nothing. -/
def settled (ts : Array Tok) : Array Tok :=
  let named := ts.map fun t => match t.kind with
    | .ident n => match otherNames.lookup n with | some m => { t with kind := .ident m } | none => t
    | _ => t
  (Array.foldl withoutStar (#[], false) (plainer named)).1

/-- The compiler's own text, where the names are the compiler's. -/
def tokensOf (src : String) (line : Nat) : Except Diag (Array Tok) :=
  return settled (← lex src.toList line #[])

/-- A program's text, whose names are made the compiler's. `own` are the types that the program has itself. -/
def programTokens (own : List String) (ts : Array Tok) : Except Diag (Array Tok) := do
  let words := Std.HashMap.ofList (coreWords ++ helperWords.filter fun (n, _) => !own.contains n)
  let old := Std.HashMap.ofList ((coreWords ++ helperWords).map fun (n, w) => (w, n))
  let mut out : Array Tok := #[]
  for h : i in [0:ts.size] do
    let t := ts[i]'(Membership.get_elem_helper h rfl)
    let .ident n := t.kind | out := out.push t; continue
    let before := ts[i - 1]?.map (·.kind)
    -- a field and a label are no type, whatever they are called
    if i > 0 && before == some (.sym ".") || ts[i + 1]?.map (·.kind) == some (.sym ":") then out := out.push t; continue
    if let some new := old[n]? then failWith t.line s!"the language's names have no `WYV` before them now: write `{new}`"
    if n == "WYV_ASSUME_NONNULL_BEGIN" || n == "WYV_ASSUME_NONNULL_END" then failWith t.line "no name can be `nil` here, so nothing has to say so: take this line out"
    if n == "WYV_ENUM" then failWith t.line "an enumeration is written `typedef enum : int { NameFirst, NameSecond = 5 } Name;`"
    out := out.push (match words[n]? with | some w => { t with kind := .ident w } | none => t)
  return settled out
where failWith {α} (line : Nat) (msg : String) : Except Diag α := .error { msg, line }

/-- The enumerations that are declared in it, each of which is another word for `int`. -/
def enumsOf : List Tok → List (String × Nat)
  | ⟨.ident "typedef", _⟩ :: ⟨.ident "enum", _⟩ :: ts => match ts.dropWhile (·.kind != .sym "}") with
    | _ :: ⟨.ident n, line⟩ :: _ => (n, line) :: enumsOf ts
    | _ => enumsOf ts
  | _ :: ts => enumsOf ts
  | [] => []

/-- The types that `typedef` gives another name, and what each stands for: `typedef int Meters;` and
    `typedef BOOL (^Before)(Ball a, Ball b);`. -/
def aliasesOf : List Tok → List (String × List Tok × Nat)
  | ⟨.ident "typedef", _⟩ :: ⟨.ident t, l⟩ :: ts =>
    if ["struct", "enum"].contains t then aliasesOf ts else match ts with
    | ⟨.ident n, line⟩ :: _ => (n, [⟨.ident t, l⟩], line) :: aliasesOf ts
    | a@⟨.sym "(", _⟩ :: b@⟨.sym "^", _⟩ :: ⟨.ident n, line⟩ :: rest => (n, ⟨.ident t, l⟩ :: a :: b :: rest.takeWhile (·.kind != .sym ";"), line) :: aliasesOf ts
    | _ => aliasesOf ts
  | _ :: ts => aliasesOf ts
  | [] => []

end Wyve
