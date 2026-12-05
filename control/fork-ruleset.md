# Fork ruleset: steps for the owner

Repository: `hyperpolymath/metamanifold-webui`. Ruleset: `control/fork-ruleset.json` (ruling R-9).

## Why

On 1 Dec a worker merged fork PRs 355 and 356 in the GitHub web interface,
without the owner's yes. The local gate (`control/pre-push-upstream.sh`) does
not run for a web merge. The worker used the owner's account, so a bypass for
admins does not stop it. This ruleset has no bypass. Nobody can update or
delete the 5 branches that feed Joshua's PRs 68-72 while it is active.

| Fork branch | Upstream PR |
| --- | --- |
| `fix/66-resumable-ssh-stages` | 68 |
| `codex/issue-65-descriptive-statistics` | 69 |
| `validation/issue-23-native-da` | 70 |
| `upstream/issue-22-mglm` | 71 |
| `feature/high-precision-diversity` | 72 |

## Apply (1 command)

```bash
gh api -X POST repos/hyperpolymath/metamanifold-webui/rulesets --input control/fork-ruleset.json
```

Or in the web interface: Settings, Rules, Rulesets, New ruleset, New branch
ruleset. Name it as in the draft. Set Enforcement status to Active. Add no
bypass actors. Add the 5 branches under Target branches, "Include by pattern".
Select "Restrict updates" and "Restrict deletions". Save.

## For a push that the owner approves

1. Set Enforcement status to Disabled.
2. The worker runs the gate and pushes.
3. Set Enforcement status to Active again.

## Not in this draft

The rule `committer_email_pattern` can refuse commits whose committer is not
HoTT-stuff, which also refuses web merges. GitHub offers metadata rules only
on some plans. Add it if Settings shows "Restrict commit metadata".
