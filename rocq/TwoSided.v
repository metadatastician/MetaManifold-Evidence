(* SPDX-License-Identifier: AGPL-3.0-or-later *)
(* SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell *)

(* Rocq recheck leg (route: re-proved) of
   agda/src/MetaManifold/Evidence/TwoSided.agda: read counts with two
   separate noise bounds (nlo for reads wrongly counted, nhi for reads
   missed), and how verdicts move between nested clades.  Statements follow
   the Agda ones; CORRESPONDENCE.adoc records the reading and every
   difference.  Proofs are by hand, reusing the order lemmas of Counts.v. *)

From Coq Require Import Arith.
From MetaManifoldEvidence Require Import ResidualEvidence Counts.
Import Prelude Core Row.

(* ------------------------------------------------------------------ *)
(* Evidence with two bounds                                            *)

(* over: the reads exceed the latent, by at most nlo.
   under: the latent exceeds the reads, by at most nhi. *)
Definition Bounded2 (nlo nhi : nat) (w : World) : Prop :=
  match w with
  | world _ d over => d ≤ nlo
  | world _ d under => d ≤ nhi
  end.

Definition Fibre2 (y nlo nhi : nat) : Type :=
  Candidate observed y (Bounded2 nlo nhi).

Definition noiseless2 (y nlo nhi : nat) : Fibre2 y nlo nhi :=
  exist _ (world y 0 under) (conj eq_refl z_le_n).

Definition case2 (y nlo nhi : nat) : Case observed y (Bounded2 nlo nhi) :=
  inhabited (noiseless2 y nlo nhi).

(* ------------------------------------------------------------------ *)
(* The fibre is the interval: y ≤ x + nlo and x ≤ y + nhi.             *)

Definition InInterval2 (y nlo nhi x : nat) : Prop :=
  (y ≤ x + nlo) /\ (x ≤ y + nhi).

Theorem fibre2_to_interval : forall {y nlo nhi : nat} (c : Fibre2 y nlo nhi),
  InInterval2 y nlo nhi (latent (proj1_sig c)).
Proof.
  intros y nlo nhi [[b d [|]] [Hobs Hb]]; simpl in *; subst y;
    unfold InInterval2; split.
  - (* over: y = b + d, latent = b, d ≤ nlo *)
    exact (plus_mono_r b Hb).
  - exact (le_trans _ _ _ (le_plus_r b d) (le_plus_r (b + d) nhi)).
  - (* under: y = b, latent = b + d, d ≤ nhi *)
    rewrite <- Nat.add_assoc. apply le_plus_r.
  - exact (plus_mono_r b Hb).
Qed.

Theorem interval_to_fibre2 : forall {y nlo nhi x : nat}, InInterval2 y nlo nhi x ->
  { c : Fibre2 y nlo nhi | latent (proj1_sig c) = x }.
Proof.
  intros y nlo nhi x [lo hi].
  destruct (le_total x y) as [xy | yx].
  - (* reads over latent by d *)
    destruct (le_diff xy) as [d xd].
    assert (dn : d ≤ nlo) by (apply (plus_cancel_r x); rewrite xd; exact lo).
    exact (exist _ (exist _ (world x d over) (conj xd dn)) eq_refl).
  - (* latent over reads by d *)
    destruct (le_diff yx) as [d yd].
    assert (dn : d ≤ nhi) by (apply (plus_cancel_r y); rewrite yd; exact hi).
    exact (exist _ (exist _ (world y d under) (conj eq_refl dn)) yd).
Defined.

(* ------------------------------------------------------------------ *)
(* Closed-form verdict                                                 *)

Definition decide (b : bool) (y nhi : nat) : Verdict :=
  match b, y, nhi with
  | true, _, _ => entailed
  | false, 0, 0 => refuted
  | false, 0, S _ => unresolved
  | false, S _, _ => unresolved
  end.

(* Agda's builtin `nlo < y` is Nat.ltb nlo y, as in Counts.v. *)
Definition verdict2 (y nlo nhi : nat) : Verdict := decide (Nat.ltb nlo y) y nhi.

(* ------------------------------------------------------------------ *)
(* Soundness                                                           *)

(* nlo < y: every candidate latent is at least one. *)
Theorem entailed2_sound : forall {y nlo nhi : nat}, S nlo ≤ y ->
  Holds (case2 y nlo nhi) Present.
Proof.
  intros y nlo nhi ny c latent0.
  destruct (fibre2_to_interval c) as [lo _].
  rewrite latent0 in lo; simpl in lo.
  exact (irrefl nlo (le_trans _ _ _ ny lo)).
Qed.

(* y = nhi = 0: the only candidate latent is 0, whatever nlo is. *)
Theorem refuted2_sound : forall {nlo : nat}, Holds (case2 0 nlo 0) Absent.
Proof.
  intros nlo c. destruct (fibre2_to_interval c) as [_ hi].
  exact (le0 hi).
Qed.

(* 1 ≤ y ≤ nlo: latent 0 and latent y are both candidates. *)
Theorem unresolved_pos_sound : forall {k nlo nhi : nat}, S k ≤ nlo ->
  (~ Holds (case2 (S k) nlo nhi) Present) /\ (~ Holds (case2 (S k) nlo nhi) Absent).
Proof.
  intros k nlo nhi yn. split.
  - intros h.
    exact (h (exist _ (world 0 (S k) over) (conj eq_refl yn)) eq_refl).
  - intros h.
    pose proof (h (noiseless2 (S k) nlo nhi)) as e; simpl in e; discriminate e.
Qed.

(* y = 0 with nhi ≥ 1: latent 0 and latent nhi are both candidates. *)
Theorem unresolved_zero_sound : forall {nlo m : nat},
  (~ Holds (case2 0 nlo (S m)) Present) /\ (~ Holds (case2 0 nlo (S m)) Absent).
Proof.
  intros nlo m. split.
  - intros h.
    exact (h (exist _ (world 0 0 over) (conj eq_refl z_le_n)) eq_refl).
  - intros h.
    pose proof (h (exist _ (world 0 (S m) under) (conj eq_refl (le_refl (S m)))))
      as e; simpl in e; discriminate e.
Qed.

Inductive Sound2 (y nlo nhi : nat) : Verdict -> Prop :=
| is_entailed2 : Holds (case2 y nlo nhi) Present -> Sound2 y nlo nhi entailed
| is_refuted2 : Holds (case2 y nlo nhi) Absent -> Sound2 y nlo nhi refuted
| is_unresolved2 : ~ Holds (case2 y nlo nhi) Present -> ~ Holds (case2 y nlo nhi) Absent ->
                   Sound2 y nlo nhi unresolved.

(* Agda: the private `sound-by`. *)
Lemma sound_by : forall y nlo nhi b, Nat.ltb nlo y = b -> Sound2 y nlo nhi (decide b y nhi).
Proof.
  intros y nlo nhi [|] eq.
  - apply is_entailed2, entailed2_sound, ltb_true, eq.
  - destruct y as [|k].
    + destruct nhi as [|m].
      * apply is_refuted2, refuted2_sound.
      * destruct (@unresolved_zero_sound nlo m) as [p q].
        apply is_unresolved2; assumption.
    + destruct (@unresolved_pos_sound k nlo nhi (ltb_false nlo (S k) eq)) as [p q].
      apply is_unresolved2; assumption.
Qed.

Theorem verdict2_sound : forall y nlo nhi : nat, Sound2 y nlo nhi (verdict2 y nlo nhi).
Proof. intros y nlo nhi. exact (sound_by y nlo nhi (Nat.ltb nlo y) eq_refl). Qed.

Theorem never_inconsistent2 : forall y nlo nhi : nat, ~ (verdict2 y nlo nhi = inconsistent).
Proof.
  intros y nlo nhi. unfold verdict2.
  destruct (Nat.ltb nlo y); [discriminate|].
  destruct y as [|k]; [destruct nhi|]; discriminate.
Qed.

(* ------------------------------------------------------------------ *)
(* The symmetric case is Counts.v                                      *)

Theorem symmetric_agrees : forall y n : nat, verdict2 y n n = verdict y n.
Proof.
  intros y n. unfold verdict2, verdict.
  destruct (Nat.ltb n y); [reflexivity|].
  destruct y as [|k]; [destruct n|]; reflexivity.
Qed.

(* ------------------------------------------------------------------ *)
(* Which bound each verdict depends on                                 *)

(* Agda: the private `≤⇒<-true`. *)
Lemma le_to_ltb_true : forall a b, S a ≤ b -> Nat.ltb a b = true.
Proof.
  induction a as [|a IH]; intros [|b] p; inversion p; subst; try reflexivity.
  exact (IH b H1).
Qed.

(* Agda: the private `<-zero`. *)
Lemma ltb_zero : forall n, Nat.ltb n 0 = false.
Proof. intros [|n]; reflexivity. Qed.

(* Agda: the private `entailed-b`. *)
Lemma entailed_b : forall b y nhi, decide b y nhi = entailed -> b = true.
Proof. intros [|] [|k] [|m] e; try reflexivity; discriminate e. Qed.

(* Agda: the private `refuted-b`. *)
Lemma refuted_b : forall b y nhi, decide b y nhi = refuted -> (y = 0) /\ (nhi = 0).
Proof. intros [|] [|k] [|m] e; try (split; reflexivity); discriminate e. Qed.

(* entailed iff nlo < y.  nhi plays no part. *)
Theorem entailed_to_lt : forall y nlo nhi, verdict2 y nlo nhi = entailed -> S nlo ≤ y.
Proof. intros y nlo nhi e. exact (ltb_true nlo y (entailed_b _ y nhi e)). Qed.

Theorem lt_to_entailed : forall y nlo nhi, S nlo ≤ y -> verdict2 y nlo nhi = entailed.
Proof. intros y nlo nhi p. unfold verdict2. rewrite (le_to_ltb_true nlo y p). reflexivity. Qed.

(* refuted iff y = nhi = 0.  nlo plays no part. *)
Theorem refuted_to_zero : forall y nlo nhi, verdict2 y nlo nhi = refuted ->
  (y = 0) /\ (nhi = 0).
Proof. intros y nlo nhi e. exact (refuted_b _ y nhi e). Qed.

Theorem zero_to_refuted : forall nlo, verdict2 0 nlo 0 = refuted.
Proof. intros nlo. unfold verdict2. rewrite (ltb_zero nlo). reflexivity. Qed.

(* ------------------------------------------------------------------ *)
(* Nested clades: if clade C lies inside clade C', then y ≤ y'.        *)

(* Zooming out keeps presence, whatever happens to the upper bound. *)
Theorem entailed_up : forall {y y' nlo : nat} (nhi nhi' : nat), y ≤ y' ->
  verdict2 y nlo nhi = entailed -> verdict2 y' nlo nhi' = entailed.
Proof.
  intros y y' nlo nhi nhi' yy e.
  exact (lt_to_entailed y' nlo nhi' (le_trans _ _ _ (entailed_to_lt y nlo nhi e) yy)).
Qed.

(* Zooming in keeps absence, whatever the lower bounds are. *)
Theorem refuted_down : forall {y y' nhi nhi' : nat} (nlo nlo' : nat),
  y ≤ y' -> nhi ≤ nhi' ->
  verdict2 y' nlo' nhi' = refuted -> verdict2 y nlo nhi = refuted.
Proof.
  intros y y' nhi nhi' nlo nlo' yy hh r.
  destruct (refuted_to_zero y' nlo' nhi' r) as [e1 e2]; subst y' nhi'.
  rewrite (le0 yy), (le0 hh). exact (zero_to_refuted nlo).
Qed.
