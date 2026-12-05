(* SPDX-License-Identifier: AGPL-3.0-or-later *)
(* SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell *)

(* Expected rejection (mirrors agda/reject/TwoSidedEntailedAtBound.agda):
   with y = nlo = 2 all of the counted reads may be wrong, so a zero latent is
   admissible and presence is not entailed, however small nhi is. *)

From MetaManifoldEvidence Require Import ResidualEvidence Counts TwoSided.
Import Prelude Core.

Definition invalid : Holds (case2 2 2 0) Present :=
  @entailed2_sound 2 2 0 (s_le_s (s_le_s z_le_n)).
