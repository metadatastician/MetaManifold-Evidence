-- SPDX-License-Identifier: AGPL-3.0-or-later
-- SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell

import Counts

/-!
Lean re-proof of `MetaManifold.Evidence.TwoSided` (agda/src/MetaManifold/Evidence/TwoSided.agda).

Read counts with two separate noise bounds: nlo bounds the reads wrongly
counted for a clade, nhi the reads that belong to it but were not counted.
The fibre is the interval y ≤ x + nlo, x ≤ y + nhi; the closed-form verdict
is sound; the symmetric case is the verdict of Counts; presence depends only
on nlo and absence only on nhi; and verdicts move between nested clades as
the zoom laws say. Statements follow the Agda ones clause for clause;
lean/CORRESPONDENCE.adoc records every deliberate difference.
-/

namespace MetaManifoldEvidence.TwoSided

open MetaManifoldEvidence.ResidualEvidence
open MetaManifoldEvidence.Counts
open Le
open Direction
open World

------------------------------------------------------------------------
-- Evidence with two bounds

/-- `over`: the reads exceed the latent, by at most nlo.
`under`: the latent exceeds the reads, by at most nhi. -/
def Bounded₂ (nlo nhi : Nat) : World → Prop
  | world _ d over => d ≤ₐ nlo
  | world _ d under => d ≤ₐ nhi

def Fibre₂ (y nlo nhi : Nat) : Type := Candidate observed y (Bounded₂ nlo nhi)

def noiseless₂ (y nlo nhi : Nat) : Fibre₂ y nlo nhi :=
  ⟨world y 0 under, rfl, «z≤n»⟩

def case₂ (y nlo nhi : Nat) : Case observed y (Bounded₂ nlo nhi) :=
  Case.inhabited (noiseless₂ y nlo nhi)

------------------------------------------------------------------------
-- The fibre is the interval: y ≤ x + nlo and x ≤ y + nhi.

def InInterval₂ (y nlo nhi x : Nat) : Prop := (y ≤ₐ x + nlo) ∧ (x ≤ₐ y + nhi)

theorem «fibre₂⇒interval» {y nlo nhi : Nat} (c : Fibre₂ y nlo nhi) :
    InInterval₂ y nlo nhi (latent c.1) :=
  by
    obtain ⟨⟨b, d, dir⟩, h, dn⟩ := c
    cases dir with
    | over =>
      -- y = b + d, latent = b, d ≤ nlo
      subst h
      exact ⟨«+-monoʳ» b dn, «≤-trans» («≤-+ʳ» b d) («≤-+ʳ» (b + d) nhi)⟩
    | under =>
      -- y = b, latent = b + d, d ≤ nhi
      subst h
      exact ⟨subst (fun t => b ≤ₐ t) («+-assoc» b d nlo).symm («≤-+ʳ» b (d + nlo)),
             «+-monoʳ» b dn⟩

def «interval⇒fibre₂» {y nlo nhi x : Nat} (i : InInterval₂ y nlo nhi x) :
    {c : Fibre₂ y nlo nhi // latent c.1 = x} :=
  match «≤-total» x y with
  | .inj₁ xy =>
    match «≤-diff» xy with
    | ⟨d, xdy⟩ =>
      ⟨⟨world x d over, xdy, «+-cancelʳ» x (subst (fun t => t ≤ₐ x + nlo) xdy.symm i.1)⟩, rfl⟩
  | .inj₂ yx =>
    match «≤-diff» yx with
    | ⟨d, ydx⟩ =>
      ⟨⟨world y d under, rfl, «+-cancelʳ» y (subst (fun t => t ≤ₐ y + nhi) ydx.symm i.2)⟩, ydx⟩

------------------------------------------------------------------------
-- Closed-form verdict

def decide : Bool → Nat → Nat → Verdict
  | true, _, _ => .entailed
  | false, 0, 0 => .refuted
  | false, 0, _ + 1 => .unresolved
  | false, _ + 1, _ => .unresolved

/-- `verdict₂`, with Agda's builtin `_<_` as `Nat.blt`, as in Counts. -/
def verdict₂ (y nlo nhi : Nat) : Verdict := decide (Nat.blt nlo y) y nhi

------------------------------------------------------------------------
-- Soundness

/-- nlo < y: every candidate latent is at least one. -/
theorem «entailed₂-sound» {y nlo nhi : Nat} : nlo + 1 ≤ₐ y → Holds (case₂ y nlo nhi) Present :=
  fun ny c latent0 =>
    «irrefl» nlo
      («≤-trans» ny (subst (fun t => y ≤ₐ t) («zero-+» nlo)
        (subst (fun t => y ≤ₐ t + nlo) latent0 («fibre₂⇒interval» c).1)))

/-- y = nhi = 0: the only candidate latent is 0, whatever nlo is. -/
theorem «refuted₂-sound» {nlo : Nat} : Holds (case₂ 0 nlo 0) Absent :=
  fun c => «≤0» («fibre₂⇒interval» c).2

/-- 1 ≤ y ≤ nlo: latent 0 and latent y are both candidates. -/
theorem «unresolved-pos-sound» {k nlo nhi : Nat} : k + 1 ≤ₐ nlo →
    (¬ Holds (case₂ (k + 1) nlo nhi) Present) ∧ (¬ Holds (case₂ (k + 1) nlo nhi) Absent) :=
  fun yn =>
    ⟨fun h => h ⟨world 0 (k + 1) over, «zero-+» (k + 1), yn⟩ rfl,
     fun h => Nat.noConfusion (h (noiseless₂ (k + 1) nlo nhi))⟩

/-- y = 0 with nhi ≥ 1: latent 0 and latent nhi are both candidates. -/
theorem «unresolved-zero-sound» {nlo m : Nat} :
    (¬ Holds (case₂ 0 nlo (m + 1)) Present) ∧ (¬ Holds (case₂ 0 nlo (m + 1)) Absent) :=
  ⟨fun h => h ⟨world 0 0 over, rfl, «z≤n»⟩ rfl,
   fun h => Nat.noConfusion ((«zero-+» (m + 1)).symm.trans (h ⟨world 0 (m + 1) under, rfl, «≤-refl»⟩))⟩

inductive Sound₂ (y nlo nhi : Nat) : Verdict → Prop where
  | «is-entailed» : Holds (case₂ y nlo nhi) Present → Sound₂ y nlo nhi .entailed
  | «is-refuted» : Holds (case₂ y nlo nhi) Absent → Sound₂ y nlo nhi .refuted
  | «is-unresolved» : ¬ Holds (case₂ y nlo nhi) Present → ¬ Holds (case₂ y nlo nhi) Absent →
      Sound₂ y nlo nhi .unresolved

/-- Agda: the private `sound-by`. -/
theorem «sound-by» : ∀ (y nlo nhi : Nat) (b : Bool), Nat.blt nlo y = b →
    Sound₂ y nlo nhi (decide b y nhi)
  | y, nlo, _, true, eq => .«is-entailed» («entailed₂-sound» («<-true» nlo y eq))
  | 0, _, 0, false, _ => .«is-refuted» «refuted₂-sound»
  | 0, nlo, m + 1, false, _ =>
    let p := «unresolved-zero-sound» (nlo := nlo) (m := m)
    .«is-unresolved» p.1 p.2
  | k + 1, nlo, nhi, false, eq =>
    let p := «unresolved-pos-sound» (k := k) (nlo := nlo) (nhi := nhi) («<-false» nlo (k + 1) eq)
    .«is-unresolved» p.1 p.2

theorem «verdict₂-sound» (y nlo nhi : Nat) : Sound₂ y nlo nhi (verdict₂ y nlo nhi) :=
  «sound-by» y nlo nhi (Nat.blt nlo y) rfl

theorem «never-inconsistent₂» (y nlo nhi : Nat) : ¬ (verdict₂ y nlo nhi = .inconsistent) := by
  have s := «verdict₂-sound» y nlo nhi
  generalize verdict₂ y nlo nhi = v at s ⊢
  cases s <;> exact fun h => Verdict.noConfusion h

------------------------------------------------------------------------
-- The symmetric case is Counts

theorem «symmetric-agrees» (y n : Nat) : verdict₂ y n n = verdict y n := by
  unfold verdict₂ verdict
  cases Nat.blt n y <;> cases y <;> cases n <;> rfl

------------------------------------------------------------------------
-- Which bound each verdict depends on

/-- Agda: the private `≤⇒<-true`. -/
theorem «≤⇒<-true» : ∀ a b : Nat, a + 1 ≤ₐ b → Nat.blt a b = true
  | _, 0, p => («suc≰zero» p).elim
  | 0, b + 1, _ => «zero-<-suc» b
  | a + 1, b + 1, p => «≤⇒<-true» a b (peel p)

/-- Agda: the private `<-zero`. -/
theorem «<-zero» : ∀ n : Nat, Nat.blt n 0 = false
  | 0 => rfl
  | _ + 1 => rfl

/-- Agda: the private `entailed-b`. -/
theorem «entailed-b» : ∀ (b : Bool) (y nhi : Nat), decide b y nhi = .entailed → b = true
  | true, _, _, _ => rfl
  | false, 0, 0, e => Verdict.noConfusion e
  | false, 0, _ + 1, e => Verdict.noConfusion e
  | false, _ + 1, _, e => Verdict.noConfusion e

/-- Agda: the private `refuted-b`. -/
theorem «refuted-b» : ∀ (b : Bool) (y nhi : Nat), decide b y nhi = .refuted →
    (y = 0) ∧ (nhi = 0)
  | true, _, _, e => Verdict.noConfusion e
  | false, 0, 0, _ => ⟨rfl, rfl⟩
  | false, 0, _ + 1, e => Verdict.noConfusion e
  | false, _ + 1, _, e => Verdict.noConfusion e

/-- entailed iff nlo < y. nhi plays no part. -/
theorem «entailed⇒lt» (y nlo nhi : Nat) : verdict₂ y nlo nhi = .entailed → nlo + 1 ≤ₐ y :=
  fun eq => «<-true» nlo y («entailed-b» (Nat.blt nlo y) y nhi eq)

theorem «lt⇒entailed» (y nlo nhi : Nat) : nlo + 1 ≤ₐ y → verdict₂ y nlo nhi = .entailed :=
  fun p => congrArg (fun b => decide b y nhi) («≤⇒<-true» nlo y p)

/-- refuted iff y = nhi = 0. nlo plays no part. -/
theorem «refuted⇒zero» (y nlo nhi : Nat) : verdict₂ y nlo nhi = .refuted → (y = 0) ∧ (nhi = 0) :=
  fun eq => «refuted-b» (Nat.blt nlo y) y nhi eq

theorem «zero⇒refuted» (nlo : Nat) : verdict₂ 0 nlo 0 = .refuted :=
  congrArg (fun b => decide b 0 0) («<-zero» nlo)

------------------------------------------------------------------------
-- Nested clades: if clade C lies inside clade C′, then y ≤ y′.

/-- Zooming out keeps presence, whatever happens to the upper bound. -/
theorem «entailed-up» {y y' nlo : Nat} (nhi nhi' : Nat) : y ≤ₐ y' →
    verdict₂ y nlo nhi = .entailed → verdict₂ y' nlo nhi' = .entailed :=
  fun yy e => «lt⇒entailed» y' nlo nhi' («≤-trans» («entailed⇒lt» y nlo nhi e) yy)

/-- Zooming in keeps absence, whatever the lower bounds are. -/
theorem «refuted-down» {y y' nhi nhi' : Nat} (nlo nlo' : Nat) : y ≤ₐ y' → nhi ≤ₐ nhi' →
    verdict₂ y' nlo' nhi' = .refuted → verdict₂ y nlo nhi = .refuted :=
  fun yy hh r =>
    let z := «refuted⇒zero» y' nlo' nhi' r
    let y0 : y = 0 := «≤0» (subst (fun t => y ≤ₐ t) z.1 yy)
    let h0 : nhi = 0 := «≤0» (subst (fun t => nhi ≤ₐ t) z.2 hh)
    subst (fun t => verdict₂ t nlo nhi = .refuted) y0.symm
      (subst (fun t => verdict₂ 0 nlo t = .refuted) h0.symm («zero⇒refuted» nlo))

end MetaManifoldEvidence.TwoSided
