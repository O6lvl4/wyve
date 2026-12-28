import Wyve.Load
import Wyve.EmitFn
/-!
  What other languages see of a module: a C header, which Swift reads as well. Nothing is
  proven of it. The layout of parameters is that of `Param.textFn` in `Wyve.EmitFn`.
-/
namespace Wyve

def cName : GTy → String
  | .f32 => "float" | .i32 => "int" | .u64 => "size_t" | .u8 => "unsigned char" | .i64 => "int64_t" | .f64 => "double"
  | .bool => "_Bool"

def cType (t : Ty) : String :=
  match t.scalar, t.elem with
  | some s, _ => cName s
  | none, some e => (if t.isConst then "const " else "") ++ cName e ++ "*"
  | none, none => "void"

/-- Words that C or C++ keep for themselves, and Wyve does not. -/
def cWords : List String :=
  ["auto", "bool", "break", "case", "catch", "char", "class", "const", "continue", "default", "delete", "do", "double",
   "else", "enum", "extern", "false", "float", "for", "friend", "goto", "if", "inline", "int", "long", "namespace", "new",
   "operator", "private", "protected", "public", "register", "restrict", "return", "short", "signed", "sizeof", "static",
   "struct", "switch", "template", "this", "throw", "true", "try", "typedef", "typename", "union", "unsigned", "using",
   "virtual", "void", "volatile", "while"]

/-- `text.bytes` is a name in the IR, but not in C. -/
def cIdent (x : String) : String :=
  let x := (x.replace "." "_").replace "$" "_"
  if cWords.contains x then x ++ "_" else x

/-- A parameter as C sees it. An array of structs is one, whatever its number of fields. -/
structure CParam where
  name : String
  type : String
  /-- of a plain value or array; none for structs -/
  plain : Option Ty

/-- A function as C sees it. -/
structure CFn where
  symbol : String
  title : String
  params : List CParam
  ret : Option GTy
  gives : Option GTy
  notes : List String
  records : List Record
  limits : List (String × Nat) := []

def boundNotes (base : String → String) (bounds : Lengths) (noalias : List String) : List String :=
  let clean (n : String) := (n.replace "." "_").replace "$" "_"
  ((bounds.filter fun (p, n) => !(base p).startsWith "self" && n != "1").map fun (p, n) =>
    s!"`{cIdent (base p)}` has to hold {clean n} elements.").eraseDups ++
  (noalias.map fun p => s!"Nothing else passed may overlap `{cIdent (base p)}`.").eraseDups

def Def.seenFromC : Def → Option CFn
  | .sys _ => none
  | .kernel ⟨k, _⟩ => some {
      symbol := k.symbol, title := s!"{k.iface} {k.selector}", ret := none, gives := none, records := [], limits := k.limits
      params := k.params.map fun p => ⟨cIdent p.name, cType p.ty, some p.ty⟩
      notes := boundNotes id k.bounds ((k.params.filter (·.noalias)).map (·.name)) ++
        k.limits.map fun (n, most) => s!"`{cIdent n}` may be at most {most}." }
  | .fn f =>
    let records := f.params.filterMap fun p => match f.home p.name with | some (r, 0) => some r | _ => none
    some {
      symbol := f.symbol, title := s!"{f.iface} {f.selector}", ret := f.ret, gives := f.gives, records
      params := f.params.filterMap fun p => match f.home p.name with
        | none => some ⟨cIdent p.name, cType p.ty, some p.ty⟩
        | some (r, 0) => some ⟨cIdent r.base, (if p.ty.isConst then "const " else "") ++ cIdent r.type ++ "*", none⟩
        | some _ => none
      notes := boundNotes f.base f.bounds ((f.params.filter (·.noalias)).map (·.name)) ++
        if f.gives.isSome then ["The result lives in the pool that is open: see `wyve_pool_open`."] else [] }

/-- The module's own functions: not those of the language or of other packages, nor `main`. -/
def Prog.seenFromC (p : Prog) : List CFn := p.filterMap fun (symbol, d) =>
  if symbol.contains '$' || (programName :: preludeNames).any fun n => symbol.startsWith (n ++ "_") then none
  else d.seenFromC

def sliceName (t : GTy) : String := "WYVArray_" ++ match t with
  | .f32 => "float" | .i32 => "int" | .u64 => "uint64" | .u8 => "byte" | .i64 => "int64" | .f64 => "double" | .bool => "bool"

/-- One definition, though several headers may bring it. -/
def once (name text : String) : String := s!"#ifndef {name}_DEFINED\n#define {name}_DEFINED\n{text}\n#endif\n"

def CFn.text (f : CFn) : String :=
  let names := f.params.map (·.name)
  let params := f.params.zipIdx.map fun (p, i) =>
    s!"{p.type} {p.name}{if (names.filter (· == p.name)).length > 1 then s!"_{i}" else ""}"
  let ret := match f.gives with | some t => sliceName t | none => (f.ret.map cName).getD "void"
  String.join ((f.title :: f.notes).map (s!"/// {·}\n")) ++
  s!"{ret} {f.symbol}({if params.isEmpty then "void" else ", ".intercalate params});\n"

def header (file : String) (p : Prog) : String :=
  let fns := p.seenFromC
  let records := (fns.flatMap (·.records)).foldl (fun out r => if out.any (·.type == r.type) then out else out ++ [r]) []
  let slices := (fns.filterMap (·.gives)).eraseDups
  let structs := records.map fun r => once (cIdent r.type) <|
    "typedef struct {\n" ++ String.join (r.fields.map fun (x, t) => s!"    {cName t} {cIdent x};\n") ++ s!"} {cIdent r.type};"
  let slices := slices.map fun t => once (sliceName t) s!"typedef struct \{ {cName t} *data; size_t length; } {sliceName t};"
  let pools := if slices.isEmpty then "" else once "WYVE_POOL" <|
    "/// Results made between the two live until the second.\ntypedef struct { void *chunk, *top; } WYVPool;\n" ++
    "WYVPool wyve_pool_open(void);\nvoid wyve_pool_close(WYVPool pool);"
  let guard := "WYVE_" ++ String.ofList ((((System.FilePath.mk file).fileStem).getD "").toList.map fun c =>
    if c.isAlphanum then c.toUpper else '_') ++ "_H"
  s!"// Made by `wyvec header` from {((System.FilePath.mk file).fileName).getD file}. Changes here will be lost.\n#ifndef {guard}\n#define {guard}\n" ++
  "#include <stddef.h>\n#include <stdint.h>\n\n#ifdef __cplusplus\n#define _Bool bool\nextern \"C\" {\n#endif\n\n" ++
  String.join ((structs ++ slices ++ (if pools.isEmpty then [] else [pools]) ++ fns.map CFn.text).map (· ++ "\n")) ++
  "#ifdef __cplusplus\n}\n#undef _Bool\n#endif\n#endif\n"

end Wyve
