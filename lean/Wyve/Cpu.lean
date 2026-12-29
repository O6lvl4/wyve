/-
  What differs with the kind of CPU, all in one place.

  What is computed never differs, only which way is taken: each is proven to do the same, so a
  measurement may choose. Those here were chosen by `bench/race` on the CPUs that are named; one that was
  not measured gets what is good everywhere.
-/
namespace Wyve

def x86 : Bool := System.Platform.target.startsWith "x86_64" || System.Platform.target.startsWith "i686"

/-- How a `near` scan sees up to 32 elements. All give the same: `runLooks_first` holds for each. -/
inductive Near where
  /-- in steps, by the length: best where the CPU foretells well, or loses little if it does not -/
  | steps
  /-- up to 32 at once, by loads that touch only the bytes that they are told to -/
  | masked
  deriving DecidableEq, Repr, Inhabited

/-- What a loop over numbers with a sign asks before it does several rounds without a check. All give the
    same: `calmly_ok` holds for each. -/
inductive Asking where
  /-- eight, if they are from -2^36 to 2^36 -/
  | small
  /-- eight, if they are from 0 to 2^31: one comparison -/
  | under
  /-- sixteen, if they are, also after eight, and what they are added to is from 0 to 2^61. No check is left
      in them, but the numbers keep more of the CPU's registers busy. -/
  | many
  deriving DecidableEq, Repr, Inhabited

/-- What LLVM is told about a loop over structs that uses some of their fields. -/
inductive Scatter where
  /-- one after the other, four of them side by side -/
  | four
  /-- one after the other -/
  | one
  /-- nothing: it gathers them into vectors -/
  | free
  deriving DecidableEq, Repr, Inhabited

/-- What Linux says about this machine. -/
structure Cpu where
  vendor : String := ""
  family : Nat := 0
  model : Nat := 0
  flags : List String := []
  deriving Inhabited

def Cpu.read (about : String) : Cpu :=
  let field (name : String) : String :=
    match (about.splitOn "\n").find? fun l => (l.takeWhile fun ch => ch != '\t' && ch != ':').toString.trimAscii.toString == name with
    | some l => (":".intercalate ((l.splitOn ":").drop 1)).trimAscii.toString
    | none => ""
  ⟨field "vendor_id", (field "cpu family").toNat?.getD 0, (field "model").toNat?.getD 0, (field "flags").splitOn " "⟩

def Cpu.masks (c : Cpu) : Bool := ["avx512bw", "avx512vl", "bmi2"].all c.flags.contains

/-- Measured on EPYC 7763 (family 25, no AVX-512), 9V74 (25, with it) and 9V45 (26), and on Xeon 8573C (6, 207)
    and 6973P and 6975P (6, 173). -/
def Cpu.asking (c : Cpu) : Asking :=
  if c.vendor == "AuthenticAMD" then
    if c.family == 25 then if c.masks then .many else .under
    else if c.family == 26 then .many else .small
  else if c.vendor == "GenuineIntel" && c.family == 6 && [173, 207].contains c.model then .many
  else .small

/-- Four side by side was measured on Apple's, one on the same x86 as `Cpu.asking`. -/
def Cpu.scatter (c : Cpu) : Scatter :=
  if !x86 then .four else if c.vendor == "AuthenticAMD" && c.family == 25 && !c.masks then .free else .one

/-- The machine that is compiled for, if it is this one. -/
initialize cpu : Cpu ← do
  unless x86 && (← IO.getEnv "WYVE_CPU") == some "native" do return {}
  return .read (← try IO.FS.readFile "/proc/cpuinfo" catch _ => pure "")

/-- `WYVE_SCAN` has another way taken, for tests. -/
initialize near : Near ← do
  match ← IO.getEnv "WYVE_SCAN" with
  | some "steps" => return .steps
  | some "masked" => return .masked
  | _ => return if cpu.masks then .masked else .steps

/-- `WYVE_ASK` has another one taken, for tests. -/
initialize asking : Asking ← do
  match ← IO.getEnv "WYVE_ASK" with
  | some "small" => return .small
  | some "under" => return .under
  | some "many" => return .many
  | _ => return cpu.asking

/-- `WYVE_SCATTER` has another one taken, for tests. -/
initialize scatter : Scatter ← do
  match ← IO.getEnv "WYVE_SCATTER" with
  | some "four" => return .four
  | some "one" => return .one
  | some "free" => return .free
  | _ => return cpu.scatter

end Wyve
