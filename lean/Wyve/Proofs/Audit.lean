import Wyve.Proofs.Scan
import Lean
import Wyve.Proofs.Effect
import Wyve.Proofs.Lower
import Wyve.Proofs.Bounds
import Wyve.Proofs.Cfg
import Wyve.Proofs.Fn
import Wyve.Proofs.Opt
import Wyve.Proofs.Flow
import Wyve.Proofs.Outer
import Wyve.Proofs.Transpose
import Wyve.Proofs.ProductSme
import Wyve.Proofs.ProductParts
/-
  The build fails if a headline theorem comes to rest on anything beyond
  Lean's standard axioms (`sorry` shows up here as `sorryAx`).
-/
open Lean Elab Command in
elab "#audit " ids:ident+ : command => do
  for id in ids do
    let n ← liftCoreM <| realizeGlobalConstNoOverloadWithInfo id
    let axs ← liftCoreM <| collectAxioms n
    for a in axs do
      unless [``propext, ``Quot.sound, ``Classical.choice].contains a do
        throwErrorAt id "{n} depends on {a}"

#audit Wyve.vectorize_exact Wyve.verified_vectorize_exact Wyve.effect_writes
  Wyve.effect_reads Wyve.lowerExpr_correct Wyve.lowerKernel_correct Wyve.lowerBody_correct
  Wyve.bounds_safe Wyve.airborne_apart Wyve.program_correct Wyve.program_safe Wyve.program_writes Wyve.compiled_correct Wyve.opt_same Wyve.best_correct Wyve.program_frees Wyve.grow_keeps Wyve.pool_frees Wyve.program_spares Wyve.take_keeps Wyve.call_behaves Wyve.ask_keeps Wyve.ask_some Wyve.puts_get Wyve.valid_iff Wyve.alloc_apart Wyve.alloc_valid Wyve.alloc_keeps
  Wyve.free_invalid Wyve.free_stays_invalid Wyve.airborne_lengths Wyve.loop_limited Wyve.airborne_limited Wyve.outer_correct Wyve.scan_correct Wyve.layout_irrelevant Wyve.transpose_correct Wyve.product_correct Wyve.product_parts
