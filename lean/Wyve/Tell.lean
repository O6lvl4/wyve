import Std.Data.HashMap
import Std.Data.HashSet
import Wyve.Opt
/-
  `wyvec why`: which run-time checks a function has, and what becomes of them.

  A second copy of the program is made in which every statement carries its line, as a
  statement of the core that does nothing: `assume "@12" "@12"`, that a variable nobody has is
  at most itself. Next to each instruction its check is put into words. `Main.lean` gives every
  check a trap of its own and asks LLVM which of them it could remove. Without the marks this
  copy has to be the program that is compiled, or `why` refuses to say anything.
-/
namespace Wyve

/-! ## Lines -/

def mark (line : String) : GS := .assume ("@" ++ line) ("@" ++ line)
def marked (line : Nat) (s : GS) : GS := .seq (mark (toString line)) s

/-- What belongs to no line, as the optimizer put it there. -/
def nowhere : String := "-"

def GS.unmarked : GS → GS
  | .seq (.assume a b) s => if a.startsWith "@" then s.unmarked else .seq (.assume a b) s.unmarked
  | .seq a b => .seq a.unmarked b.unmarked
  | .ite c a b => .ite c a.unmarked b.unmarked
  | .while c b => .while c b.unmarked
  | s => s

def GS.lastMark : GS → Option String
  | .assume a _ => if a.startsWith "@" then some a else none
  | .seq a b => b.lastMark <|> a.lastMark
  | _ => none

/-- `GS.opt`, which would not know a loop with marks in it. -/
def GS.optMarked (F : Facts) : GS → GS
  | .seq a b => .seq (a.optMarked F) (b.optMarked (F.after a))
  | .ite c a b => .ite c (a.optMarked F) (b.optMarked F)
  | .while c b => match GS.widen c b.unmarked with
    | some (g, b') =>
      let at_ (s : GS) := match b.lastMark with | some m => .seq (.assume m m) s | none => s
      .seq (mark nowhere) (.ite g (at_ (.while c b')) (at_ (.while c b.unmarked)))
    | none => GS.split c (((b.optMarked (F.kept b)).loose ((F.kept b).below c)).told (b.places ++ b.feeds b.places) ((F.kept b).useful b))
  | .set .i64 x e => GS.brief x e
  | st => st

def Def.optMarked : Def → Def
  | .fn f => .fn { f with marked := true, body := if f.accel.isSome then f.body else f.body.optMarked [] }
  | d => d

def Def.unmarked : Def → Def
  | .fn f => .fn { f with marked := false, body := f.body.unmarked }
  | d => d

/-! ## Checks in words -/

/-- A name as in the source; the compiler's own are not worth telling. -/
def shownName (x : String) : String :=
  if x.startsWith ".new." then "the new element" else if x.startsWith "." then "a result" else x

def shorter (s : String) : String := if s.length > 48 then (s.take 45).toString ++ "…" else s

def IOp.sign : IOp → String
  | .add | .wadd => "+" | .sub | .wsub => "-" | .mul | .wmul => "*" | .div => "/" | .rem => "%"
  | .and => "&" | .or => "|" | .xor => "^" | .shl => "<<" | .shr => ">>"

def GTy.shown : GTy → String
  | .i32 => "int" | .u64 => "WYVUInteger" | .f32 => "float" | .f64 => "double" | .i64 => "WYVInt64" | .u8 => "WYVByte" | .bool => "BOOL"

/-- What the registers of a block hold, as far as it goes. -/
abbrev Known := List (Nat × String)

def Opnd.shown (k : Known) : {t : GTy} → Opnd t → String
  | _, .reg _ n => (k.lookup n).getD "…"
  | _, .i32 v => toString v.toInt
  | _, .i64 v => toString v.toInt
  | _, .u64 v => toString v.toNat
  | _, .u8 v => toString v.toNat
  | _, _ => "…"

/-- In brackets, if it is more than a name. -/
def inner (s : String) : String := if s.any (· == ' ') then s!"({s})" else s

def GTy.isFloatType : GTy → Bool | .f32 | .f64 => true | _ => false

/-- What an instruction computes, for the ones after it, and the check that comes with it. -/
def GI.tell (k : Known) : GI → Known × Option String
  | .getvar _ d x => ((d, shownName x) :: k, none)
  | .size d arr _ => ((d, s!"the length of {shownName arr}") :: k, none)
  | .bin t op d a b =>
    let (x, y) := (a.shown k, b.shown k)
    let whole := s!"{inner x} {op.sign} {inner y}"
    let check := if t.isFloatType then none else match op with
      | .add | .mul => some s!"`{shorter whole}` fits `{t.shown}`"
      | .sub => some (if t = .u64 then s!"`{shorter whole}` is not below 0" else s!"`{shorter whole}` fits `{t.shown}`")
      | .div | .rem => some s!"`{shorter whole}` does not divide by 0"
      | .shl | .shr => some s!"`{shorter whole}` shifts by less than the width"
      | _ => none
    ((d, whole) :: k, check)
  | .neg _ d a => ((d, s!"-{inner (a.shown k)}") :: k, none)
  | .fma d .. => ((d, "fma(…)") :: k, none)
  | .conv a b d v =>
    let always : Bool := b matches .f32 | .f64 || a = .u8 || (a = .i32 && b = .i64)
    ((d, v.shown k) :: k, if always then none else some s!"`{shorter (v.shown k)}` fits `{b.shown}`")
  | .bits _ b d v => ((d, v.shown k) :: k, if b = .f32 then some s!"`{shorter (v.shown k)}` fits 32 bits" else none)
  | .cmp _ _ d _ _ => ((d, "…") :: k, none)
  | .load _ d arr _ i => ((d, s!"{shownName arr}[{i.shown k}]") :: k, some s!"`{shorter s!"{shownName arr}[{i.shown k}]"}` is there")
  | .store _ arr _ i _ => (k, some s!"`{shorter s!"{shownName arr}[{i.shown k}]"}` is there")
  | .alloc _ _ x _ | .grow _ _ x _ => (k, some s!"there is memory for `{shownName x}`")
  | .join _ x .. => (k, some s!"there is memory for `{shownName x}`")
  | _ => (k, none)

/-- For each instruction of a block, a comment that says where it is from or what it checks. -/
def tellAll (code : List GI) : List (List String) :=
  (code.foldl (fun (k, out) i => match i with
    | .assume a _ => (k, (if a.startsWith "@" then ["; " ++ a] else ["; ?"]) :: out)
    | _ => let (k, check) := i.tell k; (k, ["; ?" ++ check.getD ""] :: out)) (([] : Known), [])).2.reverse

/-! ## Asking LLVM -/

/-- One check in the text: whose, on which line, and what it says. -/
structure Check where
  id : Nat
  symbol : String
  line : String
  what : String
  deriving Repr, Inhabited

def checkName (n : Nat) : String := s!"wyve_check.{n}"

/-- Give every check a trap of its own. A block without a mark is on the line of the first one
    that goes to it. -/
def separate (ir : String) : String × List Check := Id.run do
  let lines := (ir.splitOn "\n").toArray
  let targets (l : String) : List String := ((l.splitOn "label %.").drop 1).map fun s =>
    "." ++ (s.takeWhile fun c => c.isAlphanum || c == '.').toString
  -- the lines on which blocks start, found by following the branches until nothing is new
  let mut starts : Std.HashMap String String := {}
  let mut again := true
  let mut tries := 0
  while again && tries < 50 do
    again := false
    tries := tries + 1
    let mut symbol := ""
    let mut now := ""
    for l in lines do
      if l.startsWith "define " then
        symbol := (((l.splitOn "@")[1]?.getD "").takeWhile (· != '(')).toString; now := ""
      else if l.startsWith ".L" && l.endsWith ":" then now := (starts[symbol ++ (l.dropEnd 1).toString]?).getD ""
      else
        let t := l.trimAscii.toString
        if t.startsWith "; @" then now := (t.drop 3).toString
        else if t.startsWith "br " && now != "" then
          for x in targets t do
            if x.startsWith ".L" && !starts.contains (symbol ++ x) then
              starts := starts.insert (symbol ++ x) now
              again := true
  let mut out : Array String := #[]
  let mut checks : Array Check := #[]
  let mut own : Array String := #[]
  let mut symbol := ""
  let mut now := ""
  let mut what := ""
  for l in lines do
    let t := l.trimAscii.toString
    if l.startsWith "define " then
      symbol := (((l.splitOn "@")[1]?.getD "").takeWhile (· != '(')).toString; now := ""; what := ""
      out := out.push l
    else if l == "}" then
      out := (out ++ own).push l
      own := #[]
    else if l.startsWith ".L" && l.endsWith ":" then
      now := (starts[symbol ++ (l.dropEnd 1).toString]?).getD ""; what := ""
      out := out.push l
    else if t.startsWith "; @" then now := (t.drop 3).toString
    else if t.startsWith "; ?" then what := (t.drop 3).toString
    else if what != "" && t.startsWith "br i1 " && (t.splitOn "label %.trap,").length == 2 then
      let n := checks.size
      checks := checks.push ⟨n, symbol, now, what⟩
      out := out.push (s!"label %.check{n},".intercalate (l.splitOn "label %.trap,"))
      own := own ++ #[s!".check{n}:", s!"  call void @{checkName n}()", "  unreachable"]
    else out := out.push l
  let declared := checks.map fun c => s!"declare void @{checkName c.id}() cold noreturn nounwind memory(inaccessiblemem: write)"
  return ("\n".intercalate (out ++ declared).toList ++ "\n", checks.toList)

/-- What is left in LLVM's result: for each function its checks, and how many loops became vectors. -/
def survivors (ir : String) : Std.HashMap String (Std.HashSet Nat × Nat) := Id.run do
  let mut all : Std.HashMap String (Std.HashSet Nat × Nat) := {}
  let mut symbol := ""
  let mut left : Std.HashSet Nat := {}
  let mut loops := 0
  for l in ir.splitOn "\n" do
    if l.startsWith "define " then
      symbol := (((l.splitOn "@")[1]?.getD "").takeWhile (· != '(')).toString; left := {}; loops := 0
    else if l == "}" then all := all.insert symbol (left, loops)
    else
      if l.startsWith "vector.body" && ((l.splitOn ":").head!.drop 11).toString.all Char.isDigit then loops := loops + 1
      if let [_, r] := l.splitOn "@wyve_check." then
        if let some n := ((r.takeWhile Char.isDigit).toString).toNat? then left := left.insert n
  return all

end Wyve
