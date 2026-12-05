-- SPDX-License-Identifier: AGPL-3.0-or-later
-- SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell

import TwoSided

open MetaManifoldEvidence.ResidualEvidence
open MetaManifoldEvidence.Counts
open MetaManifoldEvidence.TwoSided
open Le

-- Must fail: presence does not survive zooming in. A clade with 5 counted
-- reads and nlo = 1 is entailed; a clade inside it with 1 counted read is not.
-- entailed-up runs from the inner clade to the outer one, never the reverse.
theorem invalid : verdict₂ 5 1 0 = Verdict.entailed → verdict₂ 1 1 0 = Verdict.entailed := «entailed-up» (y := 1) (y' := 5) (nlo := 1) 0 0 («s≤s» «z≤n»)
