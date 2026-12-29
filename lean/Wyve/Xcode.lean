import Wyve.Header
/-!
  An Xcode project around a `.wyv` file: a command-line tool that is the program itself, or a
  bit of Swift that calls the functions. Only text is made here.
-/
namespace Wyve

/-- A string in a `project.pbxproj`. -/
def pbx (s : String) : String :=
  "\"" ++ (((s.replace "\\" "\\\\").replace "\"" "\\\"").replace "\n" "\\n").replace "\t" "\\t" ++ "\""

/-- The step that makes the header and one object for all architectures. -/
def buildScript : String :=
"set -e
\"$WYVEC\" --diagnostics=clang header \"$SCRIPT_INPUT_FILE_0\" -o \"$SCRIPT_OUTPUT_FILE_1\"
mkdir -p \"$DERIVED_FILE_DIR\"
set --
for arch in $ARCHS; do
  export WYVE_SME=0
  if [ \"$arch\" = arm64 ] && [ \"$PLATFORM_NAME\" = macosx ]; then unset WYVE_SME; fi
  part=\"$DERIVED_FILE_DIR/wyve-$arch\"
  \"$WYVEC\" --diagnostics=clang build \"$SCRIPT_INPUT_FILE_0\" --program -o \"$part.ll\"
  xcrun clang -target \"$arch-apple-$LLVM_TARGET_TRIPLE_OS_VERSION$LLVM_TARGET_TRIPLE_SUFFIX\" -O3 -mllvm -unroll-threshold=150 -mllvm -inlinehint-threshold=700 -Wno-override-module -c \"$part.ll\" -o \"$part.o\"
  set -- \"$@\" \"$part.o\"
done
xcrun lipo -create \"$@\" -output \"$SCRIPT_OUTPUT_FILE_0\"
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

/-- What leads Xcode's index to the `.wyv` files: it includes them. -/
def editorFile : String := "WyveEditor.m"

def XcodeProject.editorText (p : XcodeProject) : String :=
  "// Made by `wyvec xcode`. Leads Xcode's editor to the Wyve files; nothing is compiled with it.\n" ++
  String.join (p.sources.map fun f => s!"#import \"{if f.startsWith "/" then f else "../" ++ f}\"\n")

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
  let object := p.name ++ ".wyv.o"
  let config (n : Nat) (name : String) (xs : List (String × String)) :=
    s!"\t\t{id n} = \{isa = XCBuildConfiguration; name = {name}; buildSettings = {settings xs}; };\n"
  let configs (n a b : Nat) :=
    s!"\t\t{id n} = \{isa = XCConfigurationList; buildConfigurations = {list [id a, id b]}; defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; };\n"
  let shared := [("ALWAYS_SEARCH_USER_PATHS", "NO"), ("CLANG_ENABLE_MODULES", "YES"), ("MACOSX_DEPLOYMENT_TARGET", "13.0"),
    ("SDKROOT", "macosx"), ("SWIFT_VERSION", "5.0"),
    -- wyvec reads what the file imports, and keeps packages in the user's cache
    ("ENABLE_USER_SCRIPT_SANDBOXING", "NO"), ("WYVEC", p.wyvec)]
  let target := [("PRODUCT_NAME", p.name), ("CODE_SIGN_STYLE", "Automatic"), ("CODE_SIGN_IDENTITY", "-")] ++
    if p.swift.isSome then [("SWIFT_OBJC_BRIDGING_HEADER", s!"$(DERIVED_FILE_DIR)/{base}.h")] else []
  let editor := [("PRODUCT_NAME", "WyveEditor"), ("GCC_PREFIX_HEADER", s!"{p.name}.xcodeproj/WyveLanguage.h"),
    ("GCC_PRECOMPILE_PREFIX_HEADER", "NO"), ("CLANG_ENABLE_MODULES", "NO"), ("CLANG_ENABLE_OBJC_ARC", "NO"),
    -- in this older dialect `balls[i]` is an element of a C array, even of objects
    -- The last three keep the editor from storing what the `#import`s of a file bring: from there it
    -- would start to count errors anew, and show the first. A "relocatable" store needs a system
    -- folder, and there is none.
    ("OTHER_CFLAGS", "-w -fobjc-runtime=macosx-fragile-10.5 -ferror-limit=1 -Xclang -relocatable-pch -isysroot \"\"")]
  "// !$*UTF8*$!\n{\n\tarchiveVersion = 1;\n\tclasses = {};\n\tobjectVersion = 56;\n\tobjects = {\n" ++
  s!"\t\t{id 1} = \{isa = PBXProject; attributes = \{BuildIndependentTargetsInParallel = 1; }; buildConfigurationList = {id 10}; compatibilityVersion = \"Xcode 14.0\"; developmentRegion = en; knownRegions = (en, Base, ); mainGroup = {id 2}; productRefGroup = {id 3}; projectDirPath = \"\"; projectRoot = \"\"; targets = {list [id 4, id 0x40]}; };\n" ++
  s!"\t\t{id 2} = \{isa = PBXGroup; children = {list (files.map (id ·.1) ++ (if p.swift.isSome then [id 20] else []) ++ [id 3])}; sourceTree = \"<group>\"; };\n" ++
  s!"\t\t{id 3} = \{isa = PBXGroup; children = {list [id 21, id 22, id 0x45, id 0x47]}; name = Products; sourceTree = \"<group>\"; };\n" ++
  s!"\t\t{id 4} = \{isa = PBXNativeTarget; buildConfigurationList = {id 11}; buildPhases = {list [id 7, id 5, id 6]}; buildRules = (); dependencies = (); name = {pbx p.name}; productName = {pbx p.name}; productReference = {id 21}; productType = \"com.apple.product-type.tool\"; };\n" ++
  s!"\t\t{id 5} = \{isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = {list (if p.swift.isSome then [id 31] else [])}; runOnlyForDeploymentPostprocessing = 0; };\n" ++
  s!"\t\t{id 6} = \{isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = {list [id 30]}; runOnlyForDeploymentPostprocessing = 0; };\n" ++
  -- the first file is compiled; a change to any other has it compiled again
  s!"\t\t{id 7} = \{isa = PBXShellScriptBuildPhase; buildActionMask = 2147483647; files = (); name = \"Compile Wyve\"; inputPaths = {list (p.sources.map fun s => pbx (if s.startsWith "/" then s else "$(SRCROOT)/" ++ s))}; outputPaths = {list [pbx s!"$(BUILT_PRODUCTS_DIR)/{object}", pbx s!"$(DERIVED_FILE_DIR)/{base}.h"]}; runOnlyForDeploymentPostprocessing = 0; shellPath = /bin/sh; shellScript = {pbx buildScript}; };\n" ++
  -- Explicitly: `lastKnownFileType` is not enough for the editor, which then goes by the ending and
  -- shows plain text.
  String.join (files.map fun (n, path) => ref n path "explicitFileType = sourcecode.c.objc;") ++
  (p.swift.map (ref 20 · "lastKnownFileType = sourcecode.swift;")).getD "" ++
  s!"\t\t{id 21} = \{isa = PBXFileReference; explicitFileType = \"compiled.mach-o.executable\"; includeInIndex = 0; path = {pbx p.name}; sourceTree = BUILT_PRODUCTS_DIR; };\n" ++
  s!"\t\t{id 22} = \{isa = PBXFileReference; explicitFileType = \"compiled.mach-o.objfile\"; includeInIndex = 0; path = {pbx object}; sourceTree = BUILT_PRODUCTS_DIR; };\n" ++
  s!"\t\t{id 30} = \{isa = PBXBuildFile; fileRef = {id 22}; };\n" ++
  (if p.swift.isSome then s!"\t\t{id 31} = \{isa = PBXBuildFile; fileRef = {id 20}; };\n" else "") ++
  -- A target that is never built: with it, Xcode's editor takes the files for Objective-C. They are
  -- in no other: the editor would ask that one how to read them, and get no answer. A
  -- file has to be in it for the editor to read it as such. But the index, which knows of the other
  -- files, leaves out what does not end in `.m` or the like, unless such a file includes it.
  s!"\t\t{id 0x40} = \{isa = PBXNativeTarget; buildConfigurationList = {id 0x42}; buildPhases = {list [id 0x41]}; buildRules = (); dependencies = (); name = WyveEditor; productName = WyveEditor; productReference = {id 0x45}; productType = \"com.apple.product-type.library.static\"; };\n" ++
  s!"\t\t{id 0x41} = \{isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = {list (id 0x46 :: files.map fun (n, _) => id (n + 1000))}; runOnlyForDeploymentPostprocessing = 0; };\n" ++
  String.join (files.map fun (n, _) => s!"\t\t{id (n + 1000)} = \{isa = PBXBuildFile; fileRef = {id n}; };\n") ++
  s!"\t\t{id 0x46} = \{isa = PBXBuildFile; fileRef = {id 0x47}; };\n" ++
  ref 0x47 s!"{p.name}.xcodeproj/{editorFile}" "lastKnownFileType = sourcecode.c.objc;" ++
  s!"\t\t{id 0x45} = \{isa = PBXFileReference; explicitFileType = archive.ar; includeInIndex = 0; path = libWyveEditor.a; sourceTree = BUILT_PRODUCTS_DIR; };\n" ++
  configs 0x42 0x43 0x44 ++ config 0x43 "Debug" editor ++ config 0x44 "Release" editor ++
  configs 10 12 13 ++ configs 11 14 15 ++
  config 12 "Debug" (shared ++ [("ONLY_ACTIVE_ARCH", "YES"), ("SWIFT_OPTIMIZATION_LEVEL", "-Onone"), ("DEBUG_INFORMATION_FORMAT", "dwarf")]) ++
  config 13 "Release" (shared ++ [("SWIFT_COMPILATION_MODE", "wholemodule"), ("DEBUG_INFORMATION_FORMAT", "dwarf-with-dsym")]) ++
  config 14 "Debug" target ++ config 15 "Release" target ++
  s!"\t};\n\trootObject = {id 1};\n}\n"

/-- What Objective-C has to be told to make sense of Wyve. Only Xcode's editor reads this, for
    completion and for jumping to definitions; no code comes of it.

    Right Wyve is not always right Objective-C: structs as values. Two errors at the
    end, with a limit of one, keep those from being shown; the editor still reads all of the file. -/
def languageHeader : String :=
"// Made by `wyvec xcode`. Lets Xcode's editor read Wyve as Objective-C; nothing is compiled with it.
#if defined(WYV_PILE_3)
#pragma push_macro(\"in\")
#define in = {0}; ; (void)
#pragma push_macro(\"in\")
#undef in
#elif defined(WYV_PILE_2)
#define WYV_PILE_3
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#undef WYV_PILE_3
#elif defined(WYV_PILE_1)
#define WYV_PILE_2
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#undef WYV_PILE_2
#else
#define WYV_PILE_1
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#undef WYV_PILE_1

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
typedef unsigned char Byte;
typedef int64_t Int64;
typedef uint64_t UInt64;
typedef int Int32;
typedef Int64 Integer;
typedef UInt64 UInteger;
typedef bool BOOL;
#define YES ((BOOL)1)
#define NO ((BOOL)0)

// `@bounds(x: n)` and the like become `@property …`, which may stand in the same places.
#define WYV_JOIN2(a, b) a##b
#define WYV_JOIN(a, b) WYV_JOIN2(a, b)
#define WYV_CONTRACT property(class, readonly) int WYV_JOIN(_wyv_contract_, __COUNTER__);
#define effect(...) WYV_CONTRACT
#define bounds(...) WYV_CONTRACT
#define vectorize(...) WYV_CONTRACT
#define limit(...) WYV_CONTRACT
#define align(...) WYV_CONTRACT
#define peak(...) WYV_CONTRACT
#define profile(...) WYV_CONTRACT
#define outer(...) WYV_CONTRACT
#define transpose(...) WYV_CONTRACT
#define product(...) WYV_CONTRACT
#define scan(...) WYV_CONTRACT
#define fp(...) WYV_CONTRACT
#define layout(...) class Struct;
// the names in it are of CPUs, which clang does not know
#define available(...) available(macOS 10.0, *)

__attribute__((objc_root_class)) @interface Struct
@end
@interface String : Struct
@property(readonly) UInteger length;
- (BOOL)isEqualToString:(String *)other;
- (BOOL)hasPrefix:(String *)start;
- (BOOL)hasSuffix:(String *)end;
- (UInteger)indexOf:(Byte)byte;
- (UInteger)indexOfString:(String *)part;
- (int)compare:(String *)other;
- (int)intValue;
- (double)doubleValue;
- (String *)substringFrom:(UInteger)start length:(UInteger)length;
- (String *)stringByAppendingString:(String *)other;
+ (String *)stringWithFormat:(String *)format, ...;
+ (String *)stringWithContentsOfFile:(String *)path;
- (BOOL)writeToFile:(String *)path;
- (BOOL)appendToFile:(String *)path;
@end
@interface NSConstantString : String { char *bytes; unsigned int count; }
@end
@interface Array<T> : Struct
@property(readonly) UInteger length;
@end
@interface MutableArray<T> : Array<T>
@property(readonly) UInteger count;
+ (MutableArray<T> *)array;
+ (MutableArray<T> *)arrayWithCapacity:(UInteger)capacity;
+ (MutableArray<T> *)arrayWithLength:(UInteger)length;
- (void)addObject:(T)object;
- (void)removeLastObject;
- (void)removeAllObjects;
@end
@interface Dictionary<K, V> : Struct
@property(readonly) UInteger count;
- (BOOL)containsKey:(K)key;
- (K)keyAtIndex:(UInteger)index;
- (V)valueAtIndex:(UInteger)index;
- (Array<UInt64> *)indexesSortedByKey;
- (Array<UInt64> *)indexesSortedByValue;
@end
@interface MutableDictionary<K, V> : Dictionary<K, V>
+ (instancetype)dictionary;
- (void)removeAllObjects;
@end
@interface File : Struct
+ (BOOL)isReadableFileAtPath:(String *)path;
@end
@interface Input : Struct
+ (String *)readToEnd;
+ (String *)readLine;
@end
@interface ProcessInfo : Struct
+ (UInteger)argumentCount;
+ (String *)argumentAtIndex:(UInteger)index;
@end
@interface Bits : Struct
+ (UInt64)ofDouble:(double)x;
+ (UInt64)ofFloat:(float)x;
+ (double)toDouble:(UInt64)bits;
+ (float)toFloat:(UInt64)bits;
@end
@interface Math : Struct
+ (float)exp:(float)x;
@end
void Log(id format, ...);
void Print(id format, ...);
float fma(float a, float b, float c);

// Objective-C goes through objects only, and drops a loop over numbers or structs with all that is
// in it. So `for (int x in xs)` is read as `for (int x = {0}; ; (void)xs)`. `in` means this only
// between the round brackets of a `for`, as it may be a label too: each `for` takes the meaning from
// a pile, and then the plain word again. The pile, made at the top, is enough for 4096 loops.
#define for(...) _Pragma(\"pop_macro(\\\"in\\\")\") for (__VA_ARGS__) _Pragma(\"pop_macro(\\\"in\\\")\")

// Two errors on purpose. With a limit of one, clang reads on after them but keeps quiet about what
// is Wyve and not Objective-C. (A missing file would not do: the editor goes on after fatal errors.)
#error Nothing is wrong here
#error Nothing is wrong here
#endif
"

/-- Runs the program, and is the only scheme: the target for the editor is not to be built. -/
def scheme (name : String) : String :=
  let esc (s : String) := (((s.replace "&" "&amp;").replace "<" "&lt;").replace ">" "&gt;").replace "\"" "&quot;"
  let ref := s!"<BuildableReference BuildableIdentifier=\"primary\" BlueprintIdentifier=\"575956450000000000000004\" BuildableName=\"{esc name}\" BlueprintName=\"{esc name}\" ReferencedContainer=\"container:{esc name}.xcodeproj\"/>"
  "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<Scheme version=\"1.7\">\n" ++
  "<BuildAction parallelizeBuildables=\"YES\" buildImplicitDependencies=\"YES\"><BuildActionEntries><BuildActionEntry buildForTesting=\"YES\" buildForRunning=\"YES\" buildForProfiling=\"YES\" buildForArchiving=\"YES\" buildForAnalyzing=\"YES\">" ++ ref ++ "</BuildActionEntry></BuildActionEntries></BuildAction>\n" ++
  "<LaunchAction buildConfiguration=\"Debug\" selectedDebuggerIdentifier=\"Xcode.DebuggerFoundation.Debugger.LLDB\" selectedLauncherIdentifier=\"Xcode.DebuggerFoundation.Launcher.LLDB\" launchStyle=\"0\" useCustomWorkingDirectory=\"NO\"><BuildableProductRunnable runnableDebuggingMode=\"0\">" ++ ref ++ "</BuildableProductRunnable></LaunchAction>\n" ++
  "<ProfileAction buildConfiguration=\"Release\" shouldUseLaunchSchemeArgsEnv=\"YES\"><BuildableProductRunnable runnableDebuggingMode=\"0\">" ++ ref ++ "</BuildableProductRunnable></ProfileAction>\n" ++
  "<ArchiveAction buildConfiguration=\"Release\" revealArchiveInOrganizer=\"YES\"/>\n</Scheme>\n"

/-- Keeps Xcode from making a scheme for the editor's target. -/
def workspaceSettings : String :=
  "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">\n" ++
  "<plist version=\"1.0\"><dict><key>IDEWorkspaceSharedSettings_AutocreateContextsIfNeeded</key><false/></dict></plist>\n"

/-- The project's files, as paths within it. -/
def XcodeProject.files (p : XcodeProject) : List (String × String) :=
  [("project.pbxproj", p.text), ("WyveLanguage.h", languageHeader), (editorFile, p.editorText),
   (s!"xcshareddata/xcschemes/{p.name}.xcscheme", scheme p.name),
   ("project.xcworkspace/contents.xcworkspacedata", "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<Workspace version=\"1.0\"><FileRef location=\"self:\"/></Workspace>\n"),
   ("project.xcworkspace/xcshareddata/WorkspaceSettings.xcsettings", workspaceSettings)]

end Wyve
