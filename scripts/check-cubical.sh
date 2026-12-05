#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
#
# The full Cubical Agda profile: a separate, proposed proof profile under
# standards PROOF-POLICY §2.1 ("explicit, separately reviewed proof
# profile"). It is NOT the canonical invocation and NOT a receipt for it;
# scripts/check.sh stays the canonical check. agda/CUBICAL-PROFILE.adoc
# says what a pass here shows and what it does not.
#
#   1. The prover is Agda 2.6.4.3.
#   2. The unchanged sources (their pragma says --cubical-compatible) are
#      checked with --safe --cubical added on the command line.
#   3. Every warning is UnsupportedIndexedMatch, and the set of places it
#      is raised equals agda/cubical-warnings.txt exactly: a new indexed
#      match fails the profile until the list is updated in review, and a
#      removed one fails it until the list is shortened.
#   4. Every module under agda/reject still fails under --cubical.
# Requires scripts/fetch-layer-a.sh to have run (or RET_SRC).
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
export LC_ALL="${LC_ALL:-C.UTF-8}"
prover="${AGDA:-agda}"
ret_src="${RET_SRC:-_build/dependencies/residual-evidence-types/src}"
fail() { echo "ERROR: $*" >&2; exit 1; }
test -f "$ret_src/ResidualEvidence/Core.agda" ||
  fail "residual-evidence-types not found at $ret_src (run scripts/fetch-layer-a.sh)"

# 1. Toolchain.
version="$("$prover" --version)"
[[ "$version" == 'Agda version 2.6.4.3' ]] || fail "expected Agda version 2.6.4.3, got: $version"
echo "$version"

flags=(--safe --cubical --no-libraries --ignore-interfaces --double-check -i agda/src -i "$ret_src")
logs=_build/check-logs/cubical
mkdir -p "$logs"

# 2. The positive set under --cubical.
"$prover" "${flags[@]}" agda/src/MetaManifold/Evidence/All.agda >"$logs/All.log" 2>&1 ||
  { cat -- "$logs/All.log"; fail 'the positive set does not check under --safe --cubical'; }
echo 'PASS: every module checks under --safe --cubical'

# 3. The warnings, as "file:range" with the dependency root written ret:.
kinds="$(grep -E '^warning: ' "$logs/All.log" | sort -u)"
if [[ -n "$kinds" && "$kinds" != 'warning: -W[no]UnsupportedIndexedMatch' ]]; then
  printf '%s\n' "$kinds"; fail 'a warning other than UnsupportedIndexedMatch'
fi
awk -v ret="$ret_src/" '
  /^warning: / { if (loc != "") print loc; loc = ""; next }
  { loc = "" }
  /\.agda:[0-9]+,[0-9]+/ { l = $0; sub(/^.*\/agda\/src\//, "agda/src/", l)
    i = index(l, ret); if (i > 0) l = "ret:" substr(l, i + length(ret))
    loc = l }' "$logs/All.log" | sort -u >"$logs/sites.txt"
grep -vE '^(#|$)' agda/cubical-warnings.txt | sort -u >"$logs/expected.txt"
if ! diff -u "$logs/expected.txt" "$logs/sites.txt"; then
  fail 'UnsupportedIndexedMatch sites differ from agda/cubical-warnings.txt'
fi
echo "PASS: $(wc -l <"$logs/sites.txt") UnsupportedIndexedMatch sites, exactly those in agda/cubical-warnings.txt"

# 4. Expected rejections stay rejections.
shopt -s nullglob
rejects=(agda/reject/*.agda)
shopt -u nullglob
(( ${#rejects[@]} > 0 )) || fail 'no expected-rejection modules under agda/reject'
for file in "${rejects[@]}"; do
  name="$(basename -- "$file" .agda)"
  if "$prover" "${flags[@]}" -i agda/reject "$file" >"$logs/reject-$name.log" 2>&1; then
    fail "accepted under --cubical: $file"
  fi
  grep -Eq "/$name\.agda:[0-9]+,[0-9]+" "$logs/reject-$name.log" ||
    { cat -- "$logs/reject-$name.log"; fail "$file failed for a reason outside the file"; }
done
echo "PASS: cubical profile: positive set checks, ${#rejects[@]} expected rejections still refused"
