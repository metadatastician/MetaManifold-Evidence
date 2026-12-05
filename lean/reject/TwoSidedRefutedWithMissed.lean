-- SPDX-License-Identifier: AGPL-3.0-or-later
-- SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell

import TwoSided

open MetaManifoldEvidence.ResidualEvidence
open MetaManifoldEvidence.Counts
open MetaManifoldEvidence.TwoSided
open Le

-- Must fail: no read is counted, but one read may have been missed (nhi = 1),
-- so absence is not established. The verdict is unresolved, not refuted.
theorem invalid : verdict₂ 0 0 1 = Verdict.refuted := rfl
