import Wyve.Header
/-!
  An Xcode project around a `.wyv` file: a command-line tool that is the program itself, or a
  bit of Swift that calls the functions. Only text is made here.
-/
namespace Wyve

/-- A string in a `project.pbxproj`. -/
def pbx (s : String) : String :=
  "\"" ++ (((s.replace "\\" "\\\\").replace "\"" "\\\"").replace "\n" "\\n").replace "\t" "\\t" ++ "\""

/-- What Xcode does with a `.wyv` file, for one architecture at a time: the header and the object. -/
def buildRule : String :=
"set -e
export WYVE_SME=0
if [ \"$CURRENT_ARCH\" = arm64 ] && [ \"$PLATFORM_NAME\" = macosx ]; then unset WYVE_SME; fi
ir=\"${SCRIPT_OUTPUT_FILE_0%.o}.ll\"
\"$WYVEC\" --diagnostics=clang header \"$INPUT_FILE_PATH\" -o \"$SCRIPT_OUTPUT_FILE_1\"
\"$WYVEC\" --diagnostics=clang build \"$INPUT_FILE_PATH\" --program -o \"$ir\"
xcrun clang -target \"$CURRENT_ARCH-apple-$LLVM_TARGET_TRIPLE_OS_VERSION$LLVM_TARGET_TRIPLE_SUFFIX\" -O2 -Wno-override-module -c \"$ir\" -o \"$SCRIPT_OUTPUT_FILE_0\"
"

/-- Swift keeps other words for itself than C does. -/
def swiftIdent (x : String) : String :=
  if ["as", "func", "guard", "import", "in", "init", "internal", "is", "let", "nil", "protocol", "repeat", "self",
      "subscript", "super", "var", "where", "extension", "defer", "fallthrough", "rethrows", "throws"].contains x then s!"`{x}`" else x

/-- A function that can be tried on made-up numbers: it takes plain values and arrays. -/
def CFn.easy (f : CFn) : Bool := f.gives.isNone && f.params.all (·.plain.isSome)

/-- `main.swift`: calls the first function that is easy to call. -/
def swiftSample (fns : List CFn) : String :=
  let start := "// Yours to change: `wyvec` does not write this file again.\n"
  match fns.find? (·.easy) with
  | none => start ++ "// The functions of the .wyv file can be called here by their names in its header:\n" ++
      String.join (fns.map (s!"//   {·.symbol}\n")) ++ "print(\"Hello from Swift\")\n"
  | some f =>
    let lets := f.params.map fun p =>
      let made (t : GTy) (x : String) := match t with
        | .f32 => s!"Float({x})" | .f64 => s!"Double({x})" | .i32 => s!"Int32({x})" | .i64 => s!"Int64({x})"
        | .u8 => s!"UInt8({x})" | .u64 => x | .bool => s!"{x} % 2 == 0"
      let x := swiftIdent p.name
      match p.plain.bind (·.scalar), p.plain.bind (·.elem) with
      | some .u64, _ => s!"let {x} = {min 8 (((f.limits.find? (cIdent ·.1 == p.name)).map (·.2)).getD 8)}\n"
      | some t, _ => s!"let {x}: {swiftType t} = {if t = .bool then "true" else "2"}\n"
      | none, some t => s!"{if p.plain.any (·.isConst) then "let" else "var"} {x} = (0..<64).map \{ {made t "$0"} }\n"
      | none, none => ""
    let args := f.params.map fun p =>
      (if p.plain.any fun t => t.elem.isSome && !t.isConst then "&" else "") ++ swiftIdent p.name
    let call := s!"{f.symbol}({", ".intercalate args})"
    let written := f.params.filter (·.plain.any fun t => t.elem.isSome && !t.isConst)
    start ++ "\n" ++ String.join lets ++ "\n" ++
      (if f.ret.isSome then s!"print(\"{f.symbol} =\", {call})\n" else call ++ "\n") ++
      String.join (written.map fun p => s!"print(\"{p.name} =\", {swiftIdent p.name}.prefix(8))\n")
where
  swiftType : GTy → String
    | .f32 => "Float" | .f64 => "Double" | .i32 => "Int32" | .i64 => "Int64" | .u8 => "UInt8" | .u64 => "Int" | .bool => "Bool"

structure XcodeProject where
  /-- of the product too -/
  name : String
  /-- where this `wyvec` is -/
  wyvec : String
  /-- the file, then what it imports, as paths from the project's folder -/
  sources : List String
  /-- the Swift file, if the program is not all in Wyve -/
  swift : Option String

def XcodeProject.text (p : XcodeProject) : String :=
  let id (n : Nat) : String :=
    let d := String.ofList (Nat.toDigits 16 n)
    "57595645" ++ String.ofList (List.replicate (16 - d.length) '0') ++ d.toUpper
  let list (xs : List String) := "(" ++ String.join (xs.map (· ++ ", ")) ++ ")"
  let settings (xs : List (String × String)) := "{" ++ String.join (xs.map fun (k, v) => s!"{k} = {pbx v}; ") ++ "}"
  let ref (n : Nat) (path kind : String) :=
    s!"\t\t{id n} = \{isa = PBXFileReference; {kind} name = {pbx ((System.FilePath.mk path).fileName.getD path)}; path = {pbx path}; sourceTree = {if path.startsWith "/" then "\"<absolute>\"" else "SOURCE_ROOT"}; };\n"
  let files := p.sources.zipIdx.map fun (path, i) => (100 + i, path)
  let base := ((System.FilePath.mk (p.sources.headD "")).fileStem).getD ""
  let config (n : Nat) (name : String) (xs : List (String × String)) :=
    s!"\t\t{id n} = \{isa = XCBuildConfiguration; name = {name}; buildSettings = {settings xs}; };\n"
  let configs (n a b : Nat) :=
    s!"\t\t{id n} = \{isa = XCConfigurationList; buildConfigurations = {list [id a, id b]}; defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; };\n"
  let shared := [("ALWAYS_SEARCH_USER_PATHS", "NO"), ("CLANG_ENABLE_MODULES", "YES"), ("MACOSX_DEPLOYMENT_TARGET", "13.0"),
    ("SDKROOT", "macosx"), ("SWIFT_VERSION", "5.0"),
    -- wyvec reads what the file imports, and keeps packages in the user's cache
    ("ENABLE_USER_SCRIPT_SANDBOXING", "NO"), ("WYVEC", p.wyvec)]
  let target := [("PRODUCT_NAME", p.name), ("CODE_SIGN_STYLE", "Automatic"), ("CODE_SIGN_IDENTITY", "-")] ++
    if p.swift.isSome then [("SWIFT_OBJC_BRIDGING_HEADER", s!"$(DERIVED_FILE_DIR)/$(CURRENT_ARCH)/{base}.h")] else []
  "// !$*UTF8*$!\n{\n\tarchiveVersion = 1;\n\tclasses = {};\n\tobjectVersion = 56;\n\tobjects = {\n" ++
  s!"\t\t{id 1} = \{isa = PBXProject; attributes = \{BuildIndependentTargetsInParallel = 1; }; buildConfigurationList = {id 10}; compatibilityVersion = \"Xcode 14.0\"; developmentRegion = en; knownRegions = (en, Base, ); mainGroup = {id 2}; productRefGroup = {id 3}; projectDirPath = \"\"; projectRoot = \"\"; targets = {list [id 4]}; };\n" ++
  s!"\t\t{id 2} = \{isa = PBXGroup; children = {list (files.map (id ·.1) ++ (if p.swift.isSome then [id 20] else []) ++ [id 3])}; sourceTree = \"<group>\"; };\n" ++
  s!"\t\t{id 3} = \{isa = PBXGroup; children = {list [id 21]}; name = Products; sourceTree = \"<group>\"; };\n" ++
  s!"\t\t{id 4} = \{isa = PBXNativeTarget; buildConfigurationList = {id 11}; buildPhases = {list [id 5, id 6]}; buildRules = {list [id 7]}; dependencies = (); name = {pbx p.name}; productName = {pbx p.name}; productReference = {id 21}; productType = \"com.apple.product-type.tool\"; };\n" ++
  s!"\t\t{id 5} = \{isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = {list ([id 30] ++ if p.swift.isSome then [id 31] else [])}; runOnlyForDeploymentPostprocessing = 0; };\n" ++
  s!"\t\t{id 6} = \{isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; };\n" ++
  s!"\t\t{id 7} = \{isa = PBXBuildRule; compilerSpec = com.apple.compilers.proxy.script; filePatterns = \"*.wyv\"; fileType = pattern.proxy; inputFiles = {list ((p.sources.drop 1).map fun s => pbx (if s.startsWith "/" then s else "$(SRCROOT)/" ++ s))}; isEditable = 1; name = Wyve; outputFiles = {list [pbx "$(DERIVED_FILE_DIR)/$(CURRENT_ARCH)/$(INPUT_FILE_BASE).o", pbx "$(DERIVED_FILE_DIR)/$(CURRENT_ARCH)/$(INPUT_FILE_BASE).h"]}; script = {pbx buildRule}; };\n" ++
  -- for the colours; the rule above comes before Xcode's own for this type
  String.join (files.map fun (n, path) => ref n path "lastKnownFileType = sourcecode.c.objc;") ++
  (p.swift.map (ref 20 · "lastKnownFileType = sourcecode.swift;")).getD "" ++
  s!"\t\t{id 21} = \{isa = PBXFileReference; explicitFileType = \"compiled.mach-o.executable\"; includeInIndex = 0; path = {pbx p.name}; sourceTree = BUILT_PRODUCTS_DIR; };\n" ++
  s!"\t\t{id 30} = \{isa = PBXBuildFile; fileRef = {id 100}; };\n" ++
  (if p.swift.isSome then s!"\t\t{id 31} = \{isa = PBXBuildFile; fileRef = {id 20}; };\n" else "") ++
  configs 10 12 13 ++ configs 11 14 15 ++
  config 12 "Debug" (shared ++ [("ONLY_ACTIVE_ARCH", "YES"), ("SWIFT_OPTIMIZATION_LEVEL", "-Onone"), ("DEBUG_INFORMATION_FORMAT", "dwarf")]) ++
  config 13 "Release" (shared ++ [("SWIFT_COMPILATION_MODE", "wholemodule"), ("DEBUG_INFORMATION_FORMAT", "dwarf-with-dsym")]) ++
  config 14 "Debug" target ++ config 15 "Release" target ++
  s!"\t};\n\trootObject = {id 1};\n}\n"

end Wyve
