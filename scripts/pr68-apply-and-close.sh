#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
#
# One-shot close-out driver for JoshuaJewell/MetaManifold-WebUI#68.
# Run on Linux with git, gh, and a credential that has:
#   contents:write  on hyperpolymath/MetaManifold-WebUI (--reword)
#   pull_requests:write + issues:write on JoshuaJewell/MetaManifold-WebUI (--close)
#   merge rights on JoshuaJewell/MetaManifold-WebUI:main (--close)
# For --reword, set PR68_SIGNING_KEY to the path of the registered SSH signing
# key for the allowed committer. A fork ruleset may block the push; this script
# never disables or bypasses repository rules.
#
# The companion patch is already on the PR head (85ea5a1, 10 Nov), so there is
# no patch phase. --reword removes disallowed trailers, Claude Code lines and
# fork PR numbers from every PR commit, re-signs each commit as HoTT-stuff,
# checks that the tree did not change, and force-pushes with a lease. --close
# posts and merges only when scripts/pre-push-upstream.sh accepts every PR
# commit.
set -euo pipefail

cd "$(dirname "$0")/.."
ROOT=$PWD

BASE_REPO=JoshuaJewell/MetaManifold-WebUI
FORK_REPO=hyperpolymath/MetaManifold-WebUI
FORK_BRANCH=fix/66-resumable-ssh-stages
PR=68
PINNED_HEAD=cd6439fd7261fef7251023093bf7cbf21d30e96d   # live head, read 5 Dec
REPLIES_HEAD=222f74b386fb07df197e6ff7a23a03f381d58e7a  # head after --reword; the replies cite it
GATE=$ROOT/scripts/pre-push-upstream.sh
SIGNER=355856132+HoTT-stuff@users.noreply.github.com
THREADS=(PRRT_kwDORbJW48606d5b PRRT_kwDORbJW48606d5n PRRT_kwDORbJW48606lKn)

die() { printf 'ABORT: %s\n' "$*" >&2; exit 1; }
ok()  { printf '  ok: %s\n' "$*"; }

WORK=
QDIR=
cleanup() { [[ -n "$WORK" ]] && rm -rf "$WORK"; [[ -n "$QDIR" ]] && rm -rf "$QDIR"; return 0; }   # an EXIT trap under set -e must not fail
trap cleanup EXIT

MODE=${1:---verify}
case "$MODE" in
  --verify|--reword|--close|--all) ;;
  *) printf 'usage: %s [--verify|--reword|--close|--all]\n' "$0" >&2; exit 2 ;;
esac

[[ -f "$GATE" ]] || die "$GATE is missing"
command -v gh >/dev/null || die "gh is required"
command -v git >/dev/null || die "git is required"

pr_head() { gh pr view "$PR" --repo "$BASE_REPO" --json headRefOid --jq .headRefOid; }

# Clone the fork branch with its full history and Joshua's main, and check
# that the clone is the PR head.
clone_pr() {
  [[ -n "$WORK" ]] && rm -rf "$WORK"
  WORK=$(mktemp -d)
  git clone -q --branch "$FORK_BRANCH" "https://github.com/$FORK_REPO.git" "$WORK/pr68"
  git -C "$WORK/pr68" fetch -q "https://github.com/$BASE_REPO.git" main:refs/remotes/upstream/main
  [[ "$(git -C "$WORK/pr68" rev-parse HEAD)" == "$1" ]] || die "fork branch is not the PR head $1"
}

# Run the gate over every PR commit (merge base with his main to HEAD).
gate() {
  local d=$WORK/pr68 base
  base=$(git -C "$d" merge-base HEAD upstream/main)
  ( cd "$d" && printf 'refs/heads/%s %s refs/heads/%s %s\n' \
      "$FORK_BRANCH" "$(git rev-parse HEAD)" "$FORK_BRANCH" "$base" |
    UPSTREAM_ALLOWED_COMMITTERS="$SIGNER" bash "$GATE" origin )
}

verify() {
  echo "== phase 1: verify the PR head and run the gate =="
  head=$(pr_head)
  printf '  PR #68 head: %s\n' "$head"
  [[ "$head" == "$PINNED_HEAD" ]] || \
    die "PR head moved to $head; read the new commits, then update PINNED_HEAD"
  ok "head is still the pinned $PINNED_HEAD"
  clone_pr "$head"
  if gate; then ok "the gate accepts every PR commit"; else echo "  the gate refuses PR commits: run --reword"; fi
}

reword() {
  echo "== phase 2: reword and re-sign every PR commit, then push =="
  [[ -n "${PR68_SIGNING_KEY:-}" && -f "$PR68_SIGNING_KEY" ]] || die "set PR68_SIGNING_KEY to the HoTT-stuff signing key"
  PR68_SIGNING_KEY=$(realpath -- "$PR68_SIGNING_KEY")   # the rebase runs in the clone
  gh auth status >/dev/null 2>&1 || die "gh is not authenticated"
  local d=$WORK/pr68 old new base
  old=$(git -C "$d" rev-parse HEAD)
  base=$(git -C "$d" merge-base HEAD upstream/main)
  # snip: 1 line filter on the message; the gate below is the real check.
  # Owner, 5 Dec, by selector: the new subject for cd6439f.
  local strip='grep -viE "^(co-authored-by|claude-session)[[:space:]]*:|generated (by|with) .*claude|claude\.ai/code" | sed -E -e "1s/ *\(#[0-9]+\)\$//" -e "1s/^Close the remaining SSH recovery review findings with proofs\$/Propagate interrupts through SSH probes and reuse the master to cancel/"'
  git -C "$d" -c user.name=HoTT-stuff -c user.email="$SIGNER" -c gpg.format=ssh \
      -c user.signingkey="$PR68_SIGNING_KEY" -c commit.gpgsign=true \
      rebase -q --exec "git log -1 --format=%B | $strip | git commit -q --amend -S --cleanup=whitespace -F -" "$base"
  new=$(git -C "$d" rev-parse HEAD)
  git -C "$d" diff --quiet "$old" "$new" || die "the reword changed the tree; nothing was pushed"
  gate || die "the gate still refuses a commit after the reword; nothing was pushed"
  ok "reworded $(git -C "$d" rev-list --count "$base..$new") commits, tree unchanged, gate passes"
  git -C "$d" push --force-with-lease="$FORK_BRANCH:$old" origin "HEAD:refs/heads/$FORK_BRANCH"
  ok "pushed $new to $FORK_REPO:$FORK_BRANCH"

  echo "== waiting for WebUI CI (Julia tests take about 21 minutes) =="
  gh pr checks "$PR" --repo "$BASE_REPO" --watch --interval 20
  ok "all PR #68 checks pass on the new head"
}

reply_and_resolve() {
  echo "== phase 3: post the three replies and resolve the three threads =="
  # The bodies cite lines read at REPLIES_HEAD (5 Dec). Recheck them if the head moved.
  [[ "$head" == "$REPLIES_HEAD" ]] || \
    die "head is $head, the replies cite $REPLIES_HEAD: recheck their line numbers"
  [[ "${REPLIES_CHECKED:-}" == 1 ]] || \
    die "check the line numbers in the replies against $head, then set REPLIES_CHECKED=1"
  QDIR=$(mktemp -d)
  qdir=$QDIR
  cat > "$qdir/reply.graphql" <<'EOF'
mutation($id: ID!, $body: String!) {
  addPullRequestReviewThreadReply(input: {pullRequestReviewThreadId: $id, body: $body}) {
    comment { id }
  }
}
EOF
  cat > "$qdir/resolve.graphql" <<'EOF'
mutation($id: ID!) {
  resolveReviewThread(input: {threadId: $id}) {
    thread { id isResolved }
  }
}
EOF
  cat > "$qdir/threads.graphql" <<'EOF'
query {
  repository(owner: "JoshuaJewell", name: "MetaManifold-WebUI") {
    pullRequest(number: 68) { reviewThreads(first: 100) { nodes { id isResolved } } }
  }
}
EOF

  # Drafted in notes/pr68-ssh-recovery-review.md; line numbers rechecked at 222f74b (5 Dec).
  local body1 body2 body3
  body1='Fixed at `222f74b`. A superseded journal is now reclaimed through the original host/staging root/key recorded in its own identity, and the old master it opened is closed best effort (`remote_session.jl:414-451`). `_cancel_remote` removes an attempt directly only when its worker was never installed; any other attempt goes through `cancel` and `cleanup` under its lock (`:139-154`). `_sweep` keeps its worker-plus-old-exit rule (`:319-340`); it is no longer the only path that can retire an interrupted preparation. Covered by "a superseded preparation is reclaimed instead of stranded", "a superseded attempt is removed only once its execution lock is free" and "a superseded journal closes the old master it opened".'
  body2='Fixed at `222f74b`. Receipt recovery replays the retained remote log before `cleanup` deletes the attempt (`remote_session.jl:342-357, 469-483`), byte-wise and idempotently, and every DADA2 stage entry point plus the phylogeny step now truncates only when no `.remote.json` journal is retained. Covered by "a finished attempt keeps its remote diagnostics in the stage log", "the retained remote log is replayed once" and "receipt recovery cleans up a retained attempt".'
  body3='Fixed at `222f74b`. `replay` removes the `start`/`retry` refusal for a completed attempt whose *download* failed (`remote_session.jl:507-521`), but it cannot recover a file the command never wrote: replaying that attempt would report the same error on every rerun. `8573e00` makes a zero exit with missing required outputs retire the attempt (cleanup plus an archived journal), so an explicit rerun launches a fresh one; a failed cleanup keeps the journal so no attempt is left without an owner (`:547-571`). "a zero exit without a required output is retired for a fresh attempt" toggles a flag so the unchanged command writes its output on the rerun and asserts a fresh upload and a new receipt; "a refused retirement keeps the journal so the attempt keeps its owner" covers the failed cleanup.'

  local bodies=("$body1" "$body2" "$body3")
  for i in 0 1 2; do
    id=${THREADS[$i]}
    printf '  replying to %s\n' "$id"
    local reply_id
    reply_id=$(gh api graphql -F query=@"$qdir/reply.graphql" -F id="$id" \
      -F body="${bodies[$i]}" --jq '.data.addPullRequestReviewThreadReply.comment.id')
    [[ -n "$reply_id" && "$reply_id" != null ]] || \
      die "could not post a reply on $id (check pull_requests:write / issues:write)"
    printf '  resolving %s\n' "$id"
    local resolved
    resolved=$(gh api graphql -F query=@"$qdir/resolve.graphql" -F id="$id" \
      --jq '.data.resolveReviewThread.thread.isResolved')
    [[ "$resolved" == true ]] || die "could not resolve $id"
  done

  local unresolved
  unresolved=$(gh api graphql -F query=@"$qdir/threads.graphql" \
    --jq '[.data.repository.pullRequest.reviewThreads.nodes[] | select(.isResolved==false)] | length')
  [[ "$unresolved" == 0 ]] || die "$unresolved review threads are still unresolved"
  ok "all PR #68 review threads are resolved"
}

merge_pr() {
  echo "== phase 4: merge PR #68 =="
  gh pr checks "$PR" --repo "$BASE_REPO" >/dev/null || die "PR #68 checks are not all green"
  # The merge command must be the last command in this chain, with its exit
  # code unmasked: do not pipe, redirect, or append another shell operator.
  gh pr merge "$PR" --repo "$BASE_REPO" --merge --match-head-commit "$head"
}

close() {
  head=$(pr_head)
  clone_pr "$head"
  gate || die "the gate refuses PR commits on $head; run --reword first"
  ok "the gate accepts every PR commit on $head"
  reply_and_resolve
  merge_pr
}

case "$MODE" in
  --verify) verify ;;
  --reword) verify; reword ;;
  --close)  close ;;
  --all)    verify; reword; close ;;
esac

printf '\nFinal state:\n'
gh pr view "$PR" --repo "$BASE_REPO" --json state,mergedAt,mergeCommit,headRefOid
