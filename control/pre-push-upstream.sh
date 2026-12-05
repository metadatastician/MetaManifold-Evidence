#!/usr/bin/env bash
# Pre-push gate for branches that feed JoshuaJewell/MetaManifold-WebUI.
# Install in a fork clone:  ln -s /path/to/pre-push-upstream.sh .git/hooks/pre-push
# It refuses the push if any new commit breaks a rule that the maintainer's
# CONTRIBUTING.md or the estate rules state. It prints every violation.
# Allowed committer emails: UPSTREAM_ALLOWED_COMMITTERS (space-separated).
# snip: grep checks on commit text; upgrade to a server ruleset when the owner sets one.
set -u
allowed="${UPSTREAM_ALLOWED_COMMITTERS:-355856132+HoTT-stuff@users.noreply.github.com}"
zero=0000000000000000000000000000000000000000
fail=0
say() { echo "pre-push: $1" >&2; fail=1; }

remote="${1:-}"
while read -r local_ref local_sha remote_ref remote_sha; do
  [ "$local_sha" = "$zero" ] && continue                       # branch delete
  # New branch: skip only commits that the destination remote already has.
  if [ "$remote_sha" = "$zero" ]; then range="$local_sha --not --remotes${remote:+=$remote}"; else range="$remote_sha..$local_sha"; fi
  commits=$(git rev-list $range) || { say "cannot list the commits for $remote_ref (fetch first)"; continue; }
  for c in $commits; do
    s=$(git log -1 --format=%h "$c")
    [ "$(git rev-list --parents -n1 "$c" | wc -w)" -gt 2 ] && say "$s is a merge commit (rule 2)"
    git cat-file commit "$c" | sed '/^$/q' | grep -q '^gpgsig ' || say "$s has no signature (rule 3)"
    ce=$(git log -1 --format=%ce "$c")
    case " $allowed " in *" $ce "*) ;; *) say "$s committer $ce is not allowed";; esac
    msg=$(git log -1 --format=%B "$c")
    grep -qiE '^(claude-session|co-authored-by)[[:space:]]*:' <<<"$msg" && say "$s has a Co-Authored-By or session trailer (R-5, SR-008)"
    grep -qiE 'generated (by|with) .*claude|claude\.ai/code' <<<"$msg" && say "$s names Claude Code or a session URL (R-5)"
    grep -qiE '\b(opus|sonnet|haiku|fable|mythos)\b' <<<"$msg" && say "$s names a model (SR-008)"
    # Upstream-qualified references are allowed at any length; others are checked.
    grep -qiE '#[0-9]{3,}|(hyperpolymath|metadatastician)/[A-Za-z0-9._-]+#[0-9]+' <<<"$(sed -E 's#(^|[^A-Za-z0-9-])JoshuaJewell/MetaManifold-WebUI\#[0-9]+#\1#gI' <<<"$msg")" && say "$s cites a fork PR number (his review of PR 69)"
    grep -qiE 'review (thread|finding|comment)s?|address(es)? the (review|feedback|comments?|findings?)' <<<"$(head -1 <<<"$msg")" && say "$s subject describes the review, not the change (his review of PR 70)"
  done
done
[ "$fail" -eq 0 ] || { echo "pre-push: refused. Fix the commits, or ask the owner." >&2; exit 1; }
