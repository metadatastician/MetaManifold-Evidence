(* SPDX-License-Identifier: AGPL-3.0-or-later *)
(* SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell *)

(* Expected rejection (mirrors agda/reject/TwoSidedZoomInKeepsPresence.agda):
   presence does not survive zooming in.  A clade with 5 counted reads and
   nlo = 1 is entailed; a clade inside it with 1 counted read is not.
   entailed_up runs from the inner clade to the outer one, never the reverse. *)

From MetaManifoldEvidence Require Import ResidualEvidence TwoSided.
Import Prelude Row.

Definition invalid : verdict2 5 1 0 = entailed -> verdict2 1 1 0 = entailed :=
  @entailed_up 1 5 1 0 0 (s_le_s z_le_n).
