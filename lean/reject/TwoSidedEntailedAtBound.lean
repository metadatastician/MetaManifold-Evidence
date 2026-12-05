-- SPDX-License-Identifier: AGPL-3.0-or-later
-- SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell

import TwoSided

open MetaManifoldEvidence.ResidualEvidence
open MetaManifoldEvidence.Counts
open MetaManifoldEvidence.TwoSided
open Le

-- Must fail: with y = nlo = 2 all of the counted reads may be wrong, so a zero
-- latent is admissible and presence is not entailed, however small nhi is.
theorem invalid : Holds (case₂ 2 2 0) Present := «entailed₂-sound» («s≤s» («s≤s» «z≤n»))
