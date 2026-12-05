<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->
# Notes

| file | what it is |
| --- | --- |
| `pr70-aldex2-rebuild-description.md` | draft PR body for the ALDEx2-only rebuild of upstream PR 70, staged on `MetaManifold-WebUI` branch `marina/trusting-hopper-sz1eiz` (2026-11-13); kept here because upstream ignores `docs/proposals/`. Not posted |
| `pr70-after-registration.md` | the steps that add `Manifest.toml` to the rebuild once CompositionalDA 0.1.0 is in General (General PR 175952) |
| `pr70-sign.md` | the owner-only last step: re-sign the PR 70 commits with his own SSH signing key, check, force-push and confirm Verified on GitHub. Run only after the after-registration steps are pushed |
| `fork-ruleset-draft.json` | draft ruleset for `hyperpolymath/metamanifold-webui` that freezes the 5 branches feeding upstream PRs 68-72 (2026-12-05). Not applied; the owner applies it |
| `fork-ruleset-steps.md` | why the ruleset exists, the 1 command or the clicks to apply it, and how to disable it for an approved push |
| `upstream-audit-2026-11-21.md` | audit of upstream PRs 68 to 72 and issues 22, 23, 65, 66 and 73 against each of Joshua's review requests and his CONTRIBUTING (2026-11-21). A record of findings, not a record of fixes |
| `pr70-thread-summary-2026-11-21.md` | whole-thread summary of the issue 23 / PR 70 session at 2026-11-21: owner rulings, what is done, drafted or only handed over, status, and the ordered steps still to come |
| `pr70-audit-answer-2026-11-21.md` | that session's answer to the 2026-11-21 audit of upstream PRs 68-72: what it did and did not do on Joshua's repository, finding by finding, and the pattern that caused the misses |
| `general-175952-reply-draft-2026-11-19.md` | unposted draft: CompositionalDA.jl fixes and a reply for the General reviewer (JuliaRegistries/General#175952); none of the fixes are done |
| `pr70-replies-draft-2026-11-15.md` | unposted draft: replies to Joshua and the Codex threads on upstream PR 70, to post only after the force-push and the owner re-signing |
| `issue-23-comment-draft-2026-11-12.md` | unposted draft for upstream issue 23; out of date since 2026-11-12 |
| `upstream-prs-audit-2026-11-15.md` | branch audit of upstream PRs 68-72 as of 2026-11-15 (superseded by the 2026-11-21 audit and answer) |
| `0004-pr70-native-adapter-test-seam.patch` | run, pushed and merged 2026-11-10 (hyperpolymath/MetaManifold-WebUI#319, upstream PR 70 head `1832f5c`, Codecov patch 100%): commit onto `MetaManifold-WebUI` `validation/issue-23-native-da` at `be7792f` adding the `native_backend` seam, the stand-in backend and four testsets — the 30 lines Codecov reported as uncovered, made reachable and measured |
| `0005-pr70-coverage-gates-and-estate-lanes.patch` | NOT applied, never run, and stale against the new `0004` (see the status section of `pr70-coverage-and-cicd.md`): a draft commit with patch coverage as a gate, the sensitivity/specificity measurement and its evidence checker, the mutant gate, and the hypatia / k9-deed / squabble estate lanes |
| `pr70-coverage-and-cicd.md` | what the 52.38% report was actually saying, what the two patches change, what is verified and what is not, and the follow-ups |
| `0003-fix-post-merge-conflict-regressions-prs-195-208.patch` | unified `git format-patch` commit onto `MetaManifold-WebUI` `c06c0d4` repairing all five merge-conflict regression areas across PRs `#195`–`#208` |
| `prs-195-208-merge-repair.md` | audit summary, apply instructions, and verification record for `0003-*.patch` |
| `0004-pr68-ssh-recovery-coverage.patch` | one `git format-patch` commit onto `MetaManifold-WebUI#68` head `5115109`, closing the last recovery finding and adding regression cases for the 18 changed lines Codecov reported uncovered |
| `pr68-ssh-recovery-review.md` | close-out audit for `#68` — the three open Codex threads, exact Codecov gaps, CI/merge readiness, thread IDs, commit-signature badges and draft replies |
| `pr68-parallel-ssh-and-hardening.md` | whether `pssh` fits this subsystem, the parallelism that does fit, and a prioritised security-hardening list for the SSH runner |
| `pr68-closeout-runbook.md` | conclusive PR #68 status, the exact credential blocker, every attempted write path and its 403, the three things only you can do, and the hand commands / definition of done |
| `scripts/pr68-apply-and-close.sh` | one-command `--all` driver: verify the patch, push it to the fork head, wait for green CI, reply to and resolve the three threads, then merge PR #68 (needs a write-capable credential) |
| `pr33-reply.md` | the reply to post on `MetaManifold-WebUI#33` after the rebase and README commit pushed to the fork (2026-10-14) |
| `webui-issues.md` | the five open WebUI issues: what each waits on, what moved here, and draft comments |
| the rest | the PR #25 rework, below |

# PR #25 rework — handoff

Everything here is about `MetaManifold-WebUI` PR #25 ("Add a CLR linear-model method for
differential abundance", `CHANGES_REQUESTED` by the owner on 2026-10-02). The code was written in a
throwaway clone; these are the durable parts.

| file | what it is |
| --- | --- |
| `0001-*.patch`, `0002-*.patch` | the rework, two `git format-patch` commits on `1ee3e71` |
| `pr25-rework-full.diff` | the same change as one `git diff` (14 files, +896/−186) |
| `pr25-draft-reply.md` | the reply to post on the PR, point by point against the four asks |
| `pr25-issue-rpackages.md` | the follow-up issue the reply references (provenance does not record MASS / zCompositions) |
| `pr25-rework-prompt.md` | the brief for doing this work from scratch: target repo, the four asks, the facts that cost time, acceptance list |

## Apply it

```bash
git fetch https://github.com/JoshuaJewell/MetaManifold-WebUI.git pull/25/head:pr25
git worktree add ../pr25-rework -b feat/differential-clr-rework pr25   # or checkout -B in place
cd ../pr25-rework
git am /path/to/notes/0001-*.patch /path/to/notes/0002-*.patch
```

Verified by applying exactly that way in a clean worktree at `1ee3e71`: `git apply --check` clean,
`git am` clean, resulting tree byte-identical to the one these patches were made from.

The commits are authored as `Jonathan D.A. Jewell <6759885+hyperpolymath@users.noreply.github.com>`
(the identity configured in the Arena clone). To make them yours with your own details instead:

```bash
git rebase -i --exec 'git commit --amend --no-edit --reset-author' 1ee3e71
```

One commit instead of two, if that is preferred: `git apply pr25-rework-full.diff && git commit -a`.

Then, when it has been read:

```bash
git push origin feat/differential-clr-rework:feat/differential-clr      # updates PR #25 in place
gh pr comment 25 --repo hyperpolymath/MetaManifold-WebUI --body-file notes/pr25-draft-reply.md
```

Neither was run from here: pushing to someone else's PR branch and posting a reply under their
account are the two steps that should stay with the person who owns the timeline.

## What is and is not verified

Ran, and green:

- `bun install --frozen-lockfile`, `bun run test` (32 pass, 0 fail, 81 expectations) and
  `bun run typecheck` in `frontend/` — including three new tests for `zeroReplacementLine`.
- The guard's arithmetic, the prevalence advice and both new fixtures (the 4×4 `test_zero_replacement`
  table and the 40×24 sparse `test_differential` one) were worked out by hand and re-derived
  independently, because the assertions quote exact numbers (`29.9` against a total of `15`; `780`
  against `212`; advice `0.05` where the offending taxa are seen in `1` of `40`).

Not run, and this is the gap:

- **No Julia.** The sandbox could not reach `pkg.julialang.org`, the release asset host, or
  `deb.debian.org`, and there is no `R` either — so nothing in `src/analysis/*.jl` was compiled, let
  alone executed. `CI` is the first thing that will actually run it. As a substitute, every changed
  `.jl` file went through a token-level structure check (pygments' Julia lexer: block openers against
  `end`s, brackets, unterminated strings, with strings and comments excluded so the embedded R cannot
  fake a keyword). All five files are balanced; the only diagnostics are the lexer tripping on `\"`
  inside R string literals, which it also does in untouched pre-existing code (`_FIT_R`), so it says
  nothing about these edits.
- The RCall paths — `zCompositions::multRepl`, `stats::t.test`, the global-environment handoff and
  cleanup — have never met R. They are written against the packages' documented signatures
  (`multRepl(X, label, dl, frac, imp.missing, closure, z.warning, z.delete, delta)`;
  `t.test.default`'s estimate being `mean(x) − mean(y)`), not against a run.
- The three added `renv.lock` entries are hand-written metadata in renv's format, in renv's key
  order, with the file still valid JSON and the same 81 → 84 package count. They should be replaced
  by a real `renv::snapshot()` under R 4.5.0 before merge; `test/unit/test_install_pins.jl` only
  compares the R and Bioconductor *runtime* versions against `config/pins.yml`, so the hand-written
  entries will not fail CI — they will just be less trustworthy than a snapshot.

The likeliest first CI failures, in order, so they are not a surprise: a Julia typing detail in the
new code (e.g. `Matrix{Float64}(RCall.rcopy(...))` or a `Union` in a signature); the exact wording of
an R error message that a test asserts on; a zCompositions argument name that moved. All three are
one-line fixes, and all three are things that only an execution can catch.
