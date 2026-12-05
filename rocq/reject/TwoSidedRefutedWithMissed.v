(* SPDX-License-Identifier: AGPL-3.0-or-later *)
(* SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell *)

(* Expected rejection (mirrors agda/reject/TwoSidedRefutedWithMissed.agda):
   no read is counted, but one read may have been missed (nhi = 1), so
   absence is not established.  The verdict is unresolved, not refuted. *)

From MetaManifoldEvidence Require Import ResidualEvidence TwoSided.
Import Row.

Definition invalid : verdict2 0 0 1 = refuted :=
  eq_refl.
