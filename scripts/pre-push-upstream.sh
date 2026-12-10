#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
# Local pre-push guard for branches that feed JoshuaJewell/MetaManifold-WebUI.
# Install in a fork clone: ln -s /path/to/MetaManifold-Evidence/scripts/pre-push-upstream.sh .git/hooks/pre-push
# This checks new commits against the upstream contribution rules. It is a
# local safeguard, not a substitute for any server-side rules.
# Allowed committer emails: UPSTREAM_ALLOWED_COMMITTERS (space-separated).
set -u
allowed="${UPSTREAM_ALLOWED_COMMITTERS:-355856132+HoTT-stuff@users.noreply.github.com}"
zero=0000000000000000000000000000000000000000
fail=0
say() { echo "pre-push: $1" >&2; fail=1; }

remote="${1:-}"
while read -r local_ref local_sha remote_ref remote_sha; do
  [ "$local_sha" = "$zero" ] && continue                       # branch delete
  if [ "$remote_sha" = "$zero" ]; then
    if [ -n "$remote" ]; then
      range=("$local_sha" --not "--remotes=$remote")
    else
      range=("$local_sha" --not --remotes)
    fi
  else
    range=("$remote_sha..$local_sha")
  fi
  commits=$(git rev-list "${range[@]}") || { say "cannot list the commits for $remote_ref (fetch first)"; continue; }
  for c in $commits; do
    s=$(git log -1 --format=%h "$c")
    [ "$(git rev-list --parents -n1 "$c" | wc -w)" -gt 2 ] && say "$s is a merge commit"
    git cat-file commit "$c" | sed '/^$/q' | grep -q '^gpgsig ' || say "$s has no signature"
    ce=$(git log -1 --format=%ce "$c")
    case " $allowed " in *" $ce "*) ;; *) say "$s committer $ce is not allowed";; esac
    msg=$(git log -1 --format=%B "$c")
    grep -qiE '^(claude-session|co-authored-by)[[:space:]]*:' <<<"$msg" && say "$s has a co-author or session trailer"
    grep -qiE 'generated (by|with) .*claude|claude\.ai/code' <<<"$msg" && say "$s names Claude Code or a session URL"
    grep -qiE '\b(opus|sonnet|haiku|fable|mythos)\b' <<<"$msg" && say "$s names a model"
    # Upstream-qualified references are allowed at any length; other PR IDs are checked.
    grep -qiE '#[0-9]{3,}|(hyperpolymath|metadatastician)/[A-Za-z0-9._-]+#[0-9]+' <<<"$(sed -E 's#(^|[^A-Za-z0-9-])JoshuaJewell/MetaManifold-WebUI\#[0-9]+#\1#gI' <<<"$msg")" && say "$s cites a non-upstream pull request number"
    grep -qiE 'review (thread|finding|comment)s?|address(es)? the (review|feedback|comments?|findings?)' <<<"$(head -1 <<<"$msg")" && say "$s subject describes a review rather than a change"
  done
done
[ "$fail" -eq 0 ] || { echo "pre-push: refused. Fix the commits, or ask the owner." >&2; exit 1; }
