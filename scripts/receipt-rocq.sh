#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
#
# A per-commit receipt for the Rocq leg, in the isolated checker image that
# standards 3-practice/proof-checker-images.json lists for Rocq (PROOF-POLICY
# §8.2, PWG-1). Run inside that image; CI pins it by digest.
#
#   1. The checker is "Rocq 9.3.0, then rocqchk", as the list writes it.
#   2. Every file of rocq/_CoqProject compiles, in order, with
#      `rocq compile -Q rocq MetaManifoldEvidence`.
#   3. Print Assumptions closes every name in rocq/All.v ("Closed under the
#      global context"; no Axioms block), so `(axioms)` is empty.
#   4. rocqchk re-checks the compiled libraries from MetaManifoldEvidence.All.
#   5. The receipt record (§8.5.1 leg receipt: :run :commit :checker :image
#      :invocation :inputs-sha256 :state, inputs-manifest, axioms) is written
#      to _build/receipts/rocq.receipt. The inputs are rocq/_CoqProject and
#      every .v file it compiles, hashed as git blobs at the commit.
#
# A receipt is evidence for PWG-1 only once the Rocq leg is RECONCILED and
# every other counted witness has its own receipt in a listed image.
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
export LC_ALL=C
fail() { echo "ERROR: $*" >&2; exit 1; }

image="${RECEIPT_IMAGE:?set RECEIPT_IMAGE to the digest-pinned image this runs in}"
[[ "$image" =~ ^[^@[:space:]]+@sha256:[0-9a-f]{64}$ ]] || fail "RECEIPT_IMAGE is not NAME[:TAG]@sha256:<64 hex>: $image"
checker='Rocq 9.3.0, then rocqchk'
run="${GITHUB_RUN_ID:+github-actions/${GITHUB_REPOSITORY:-}/runs/${GITHUB_RUN_ID}/attempts/${GITHUB_RUN_ATTEMPT:-1}}"
run="${run:-local}"

# 1. Checker.
v="$(rocq --version)"; v="${v%%$'\n'*}"
[[ "$v" == 'The Rocq Prover, version 9.3.0' ]] || fail "expected The Rocq Prover, version 9.3.0, got: $v"
c="$(rocqchk --version 2>&1)"; c="${c%%$'\n'*}"
[[ "$c" == 'The Rocq Proof Checker, version 9.3.0' ]] || fail "expected rocqchk 9.3.0, got: $c"
echo "$v; $c"

commit="$(git rev-parse HEAD)"
[[ "$commit" =~ ^[0-9a-f]{40}$ ]] || fail "cannot read the source commit"
git diff --quiet HEAD -- rocq || fail 'rocq/ differs from the commit; a receipt describes a commit'

# 2. Compile.
mapfile -t order < <(grep -E '^[A-Za-z0-9_]+\.v$' rocq/_CoqProject)
(( ${#order[@]} > 0 )) || fail 'no .v files in rocq/_CoqProject'
[[ "${order[-1]}" == All.v ]] || fail 'All.v must be compiled last'
logs=_build/receipts/rocq-logs
mkdir -p "$logs"
for f in "${order[@]}"; do
  rocq compile -Q rocq MetaManifoldEvidence "rocq/$f" >"$logs/${f%.v}.log" 2>&1 ||
    { cat -- "$logs/${f%.v}.log"; fail "rocq/$f does not compile"; }
done
echo "PASS: compiled ${#order[@]} files"

# 3. Assumptions.
n_names="$(grep -c '^Print Assumptions ' rocq/All.v)"
n_closed="$(grep -cx 'Closed under the global context' "$logs/All.log")"
[[ "$n_closed" == "$n_names" ]] || { cat -- "$logs/All.log"; fail "$n_closed of $n_names names closed"; }
! grep -Eq '^(Axioms|Section Variables|Opaque constants|Transparent constants):' "$logs/All.log" ||
  fail 'Print Assumptions reported an assumption'
echo "PASS: all $n_names names closed under the global context"

# 4. Independent re-check of the compiled libraries.
rocqchk -Q rocq MetaManifoldEvidence MetaManifoldEvidence.All >"$logs/rocqchk.log" 2>&1 ||
  { cat -- "$logs/rocqchk.log"; fail 'rocqchk refused the libraries'; }
grep -qx 'Modules were successfully checked' "$logs/rocqchk.log" ||
  { cat -- "$logs/rocqchk.log"; fail 'rocqchk did not report success'; }
echo 'PASS: rocqchk: Modules were successfully checked'

# 5. Inputs and the receipt.
inputs=(rocq/_CoqProject)
for f in "${order[@]}"; do inputs+=("rocq/$f"); done
manifest="$(for p in "${inputs[@]}"; do
  printf '%s  %s\n' "$(git cat-file blob "$commit:$p" | sha256sum | cut -d' ' -f1)" "$p"
done | sort -k2)"
digest="$(printf '%s\n' "$manifest" | sha256sum | cut -d' ' -f1)"
invocation="for F in \$(rocq/_CoqProject order): rocq compile -Q rocq MetaManifoldEvidence rocq/\$F; rocqchk -Q rocq MetaManifoldEvidence MetaManifoldEvidence.All"
out=_build/receipts/rocq.receipt
{
  printf '(receipt :run "%s" :commit "%s" :checker "%s"\n' "$run" "$commit" "$checker"
  printf '  :image "%s"\n' "$image"
  printf '  :invocation "%s"\n' "$invocation"
  printf '  :inputs-sha256 "%s" :state current\n' "$digest"
  printf '  (inputs-manifest\n'
  printf '%s\n' "$manifest" | while read -r h p; do printf '    (file :path "%s" :sha256 "%s")\n' "$p" "$h"; done
  printf '  )\n  (axioms))\n'
} >"$out"
cat -- "$out"
echo "PASS: receipt for $commit written to $out ($n_names names, inputs $digest)"
