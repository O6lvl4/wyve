/-
  As much of JSON as `wyvec evidence` writes and reads. Lean has more of it, but a program that
  imports anything of `Lean` starts all of Lean each time it runs, which takes as long as
  compiling a small file.
-/
namespace Wyve

inductive Json
  | null
  | bool (b : Bool)
  /-- as it is written -/
  | num (text : String)
  | str (s : String)
  | arr (xs : List Json)
  | obj (fields : List (String × Json))
  deriving Inhabited

namespace Json

instance : Coe String Json := ⟨.str⟩
instance : Coe Bool Json := ⟨.bool⟩
instance : Coe Nat Json := ⟨fun n => .num (toString n)⟩

def quote (s : String) : String :=
  let hex (n : Nat) := String.ofList ((Nat.toDigits 16 (n + 0x10000)).drop 1)
  "\"" ++ String.join (s.toList.map fun c =>
    if c == '"' then "\\\"" else if c == '\\' then "\\\\" else if c == '\n' then "\\n" else if c == '\t' then "\\t"
    else if c.toNat < 0x20 || c.toNat == 0x7f then "\\u" ++ hex c.toNat else c.toString) ++ "\""

/-- One field or element a line, and what is empty on one. -/
partial def pretty (j : Json) (indent : String := "") : String :=
  let more := indent ++ " "
  let lines (a z : String) (xs : List String) := if xs.isEmpty then a ++ z else
    a ++ (",\n" ++ more).intercalate xs ++ z
  match j with
  | .null => "null"
  | .bool b => toString b
  | .num t => t
  | .str s => quote s
  | .arr xs => lines "[" "]" (xs.map (·.pretty more))
  | .obj fs => lines "{" "}" (fs.map fun (k, v) => quote k ++ ": " ++ v.pretty more)

def field? (j : Json) (name : String) : Except String Json := match j with
  | .obj fs => match fs.lookup name with
    | some v => .ok v
    | none => .error s!"there is no `{name}`"
  | _ => .error s!"an object with `{name}` was expected"

def str? : Json → Except String String
  | .str s => .ok s
  | _ => .error "a string was expected"

/-! ### Reading -/

private def skip : List Char → List Char
  | c :: cs => if c == ' ' || c == '\n' || c == '\r' || c == '\t' then skip cs else c :: cs
  | [] => []

private def hex4 (cs : List Char) : Option (Nat × List Char) :=
  let digit (c : Char) : Option Nat :=
    if c.isDigit then some (c.toNat - '0'.toNat) else if 'a' ≤ c && c ≤ 'f' then some (c.toNat - 'a'.toNat + 10)
    else if 'A' ≤ c && c ≤ 'F' then some (c.toNat - 'A'.toNat + 10) else none
  match cs with
  | a :: b :: c :: d :: cs => do return ((← digit a) * 4096 + (← digit b) * 256 + (← digit c) * 16 + (← digit d), cs)
  | _ => none

private partial def text (out : List Char) : List Char → Except String (String × List Char)
  | '"' :: cs => .ok (String.ofList out.reverse, cs)
  | '\\' :: 'u' :: cs => match hex4 cs with
    | some (hi, '\\' :: 'u' :: rest) => match hex4 rest with
      | some (lo, rest') =>
        if 0xd800 ≤ hi && hi < 0xdc00 && 0xdc00 ≤ lo && lo < 0xe000 then text (Char.ofNat (0x10000 + (hi - 0xd800) * 1024 + (lo - 0xdc00)) :: out) rest'
        else text (Char.ofNat hi :: out) ('\\' :: 'u' :: rest)
      | none => .error "four hexadecimal digits were expected"
    | some (n, cs) => text (Char.ofNat n :: out) cs
    | none => .error "four hexadecimal digits were expected"
  | '\\' :: c :: cs => match [('n', '\n'), ('t', '\t'), ('r', '\r'), ('b', '\x08'), ('f', '\x0c'), ('"', '"'), ('\\', '\\'), ('/', '/')].lookup c with
    | some c => text (c :: out) cs
    | none => .error s!"`\\{c}` is no escape"
  | c :: cs => if c.toNat < 0x20 then .error "a line ends inside a string" else text (c :: out) cs
  | [] => .error "a string has no end"

mutual
private partial def value (cs : List Char) : Except String (Json × List Char) :=
  let word (w : String) (j : Json) := if w.toList.isPrefixOf (skip cs) then .ok (j, (skip cs).drop w.length) else .error "a value was expected"
  match skip cs with
  | '"' :: cs => (text [] cs).map fun (s, cs) => (.str s, cs)
  | '[' :: cs => match skip cs with
    | ']' :: cs => .ok (.arr [], cs)
    | cs => items [] cs
  | '{' :: cs => match skip cs with
    | '}' :: cs => .ok (.obj [], cs)
    | cs => fields [] cs
  | 't' :: _ => word "true" (.bool true)
  | 'f' :: _ => word "false" (.bool false)
  | 'n' :: _ => word "null" .null
  | cs =>
    let n := cs.takeWhile fun c => c.isDigit || c == '-' || c == '+' || c == '.' || c == 'e' || c == 'E'
    if n.any Char.isDigit then .ok (.num (String.ofList n), cs.drop n.length) else .error "a value was expected"
private partial def items (out : List Json) (cs : List Char) : Except String (Json × List Char) := do
  let (v, cs) ← value cs
  match skip cs with
  | ',' :: cs => items (v :: out) cs
  | ']' :: cs => return (.arr (v :: out).reverse, cs)
  | _ => throw "`,` or `]` was expected"
private partial def fields (out : List (String × Json)) (cs : List Char) : Except String (Json × List Char) := do
  let '"' :: cs := skip cs | throw "a name in quotes was expected"
  let (k, cs) ← text [] cs
  let ':' :: cs := skip cs | throw "`:` was expected"
  let (v, cs) ← value cs
  match skip cs with
  | ',' :: cs => fields ((k, v) :: out) cs
  | '}' :: cs => return (.obj ((k, v) :: out).reverse, cs)
  | _ => throw "`,` or `}` was expected"
end

def parse (s : String) : Except String Json := do
  let (v, cs) ← value s.toList
  if (skip cs).isEmpty then return v else throw "there is something after the end"

end Json
end Wyve
