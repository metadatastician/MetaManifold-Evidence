# Control files for work sent to JoshuaJewell/MetaManifold-WebUI

These files exist because the same review requests came back 3 times. Every
session reported "done" from its own task list. No session compared the
maintainer's comments with the live branch.

| File | What it is | Who may change it |
| --- | --- | --- |
| `worker-brief.md` | the 1-page brief every session reads before work on these pull requests | the owner |
| `rulings.md` | every owner ruling, dated, in the owner's words. A ruling that is not here does not exist. | the owner. A session may add a row only with the state `proposed`. |
| `requests.md` | every request from the maintainer, with the evidence that answers it | any session, under the rules in the file |
| `pre-push-upstream.sh` | a git pre-push gate for the fork branches that feed the maintainer | the owner |
| `test-pre-push-upstream.sh` | its self-check: `bash control/test-pre-push-upstream.sh` | with the gate |
| `fork-ruleset.json` | the ruleset for `hyperpolymath/metamanifold-webui` that freezes the 5 branches feeding upstream PRs 68-72, with no bypass. Not applied yet | the owner. Only the owner applies it |
| `fork-ruleset.md` | why the ruleset exists, how to apply it, and how to lift it for 1 approved push | the owner |

The gate is the weakest form of the control that works. A session can skip a
local hook. A ruleset on the fork branches cannot be skipped. Only the owner
can set one: `fork-ruleset.json` is that ruleset (R-9).
