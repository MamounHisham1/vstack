---
name: v-pr-review
description: Review a pull request against a 15-point merge-readiness checklist (conflicts, CI, bugs, security, scope, tests, review state) and return a READY or NOT READY verdict backed by evidence. Use when asked to review a PR, check whether a PR is ready to merge, or rank open PRs.
---

# v-pr-review

Decide whether a pull request is ready to merge. The deliverable is a verdict with evidence, not a tour of the diff.

## When to Use

- "Is PR 123 ready to merge?", "review this PR", "which of my open PRs can I merge?"
- A final gate before merging anything, including PRs an agent opened with `v-build`.

## Input

`$ARGUMENTS` is a PR number, URL, or branch name. Nothing given means the open PR for the current branch. `all` means every open PR in the repository.

Flags, all opt-in: `--post` publish the review on the PR, `--fix` push fixes for the blockers to the PR branch, `--merge` merge when the verdict is `READY`. Add `--repo owner/name` when not standing inside the repository.

## Hard Rules

1. **Verdict first.** `READY` or `NOT READY`, on the first line, every time. No third state.
2. **Evidence or it didn't happen.** Every scorecard row cites something checkable: a `file:line`, a check name, a command's output. "Looks fine" is not evidence.
3. **No evidence is not a pass.** A criterion you could not establish is `⚠️ unverified`, never `✅`. An unverified gate blocks `READY`.
4. **Read-only by default.** No comments, reviews, pushes, or merges unless the user passed the matching flag in this run.
5. **Never execute the PR's code.** This is a diff + CI review: no dependency installs, no tests, builds, or scripts, and no checkout of the PR branch into the working tree. CI is the only thing that runs code here.
6. **Review the diff, not the description.** The PR body states intent; treat every claim in it as something to verify. Read each changed file in full, plus the code around it.
7. **Report what is there.** A red check is red even if the author explained it. A missing test is missing even if the change is small.

## Steps

1. **Collect the facts.** All read-only:

   ```bash
   gh pr view <ref> --json number,title,body,author,isDraft,baseRefName,headRefName,headRefOid,mergeable,mergeStateStatus,reviewDecision,additions,deletions,changedFiles,files,labels
   gh pr checks <ref> --json name,state,bucket        # bucket: pass | fail | pending | skipping | cancel
   gh pr diff <ref>
   gh api repos/{owner}/{repo}/compare/<base>...<head> --jq '{behind_by, ahead_by}'
   gh api graphql -F owner=<owner> -F name=<repo> -F number=<n> -f query='
     query($owner:String!, $name:String!, $number:Int!) {
       repository(owner:$owner, name:$name) {
         pullRequest(number:$number) {
           reviewThreads(first:100) { nodes { isResolved path line } }
         }
       }
     }' --jq '.data.repository.pullRequest.reviewThreads.nodes | map(select(.isResolved | not))'
   ```

   `mergeable` and `mergeStateStatus` come back `UNKNOWN` while GitHub computes them; query again before concluding. To read a file as it stands on the PR head without a checkout: `gh api -H "Accept: application/vnd.github.raw" "repos/{owner}/{repo}/contents/<path>?ref=<headRefOid>"`. When GitHub truncates a huge diff, read the files that way and say so in the report.

2. **Establish intent.** From the body: what it does, why, and how it was tested. Note each claim; they are the yardstick for scope and tests. No body, or one that contradicts the diff, is itself a finding.

3. **Read the whole diff.** Every changed file. For large files, the hunks plus enough around them to judge: callers, types, the tests that cover them. Note renames, deletions, lockfiles, binaries, and generated files.

4. **Score the 15 criteria** below. Each gets `✅` pass, `❌` fail, `⚠️` unverified, or `➖` not applicable, plus one line of evidence.

5. **Grade every finding.**
   - **P0**, must never merge: a leaked secret, a security hole, data loss, a broken build or test suite, a crash on a reachable path.
   - **P1**, fix before merge: a real bug, a missing migration or rollback path, an unhandled error path, a behavior change without tests in a tested area, a failing or unverified gate.
   - **P2**, follow-up: a design smell, a missing edge-case test, minor performance, a vague error message.
   - **P3**, nit: naming, style, wording.

6. **Decide.** `READY` when all seven gates are `✅` and no P0 or P1 exists. Everything else is `NOT READY`. A gate with nothing running behind it stays unverified, and blocking, until the user states they ran it; record that as "user-attested", never as "verified".

7. **Report** in this shape:

   ```markdown
   **NOT READY** — #123 Fix checkout timeout · 2 blockers, 1 follow-up

   | # | Criterion | Result | Evidence |
   |---|---|---|---|
   | 1 | Conflicts & mergeability | ✅ | mergeable, 0 behind main |
   | 4 | Bugs & correctness | ❌ | timer never cleared on failure |
   | … | | | |

   **Blockers**
   - **P1 · Bugs** `src/checkout.ts:88` — `timer` is never cleared when the request fails, so the callback fires on a torn-down view. Fix: clear it in the `catch`.

   **Not verified**
   - Tests: this repository has no CI. Run `npm test` and say so to turn this row into a pass.

   **Follow-ups (non-blocking)**
   - **P2** `src/cart.ts:41` — the discount loop is O(n²); fine at current sizes.
   ```

   For `all`: one table first (PR · verdict · top blocker), then the full report for each `NOT READY` PR.

8. **Act only when flagged.**
   - `--post`: publish the report with `gh pr review <n> --comment -F <report-file>`. Post the verdict as written; never soften it for the author.
   - `--fix`: fix P0 and P1 only, in a fresh worktree of the PR head (`git fetch origin <head>`, then `git worktree add --detach <dir> origin/<head>`), commit in the repo's style, `git push origin HEAD:<head>`. One fix round per PR. Poll `gh pr checks` for up to five minutes, then repeat steps 1 and 6 on the new head. Still red or still pending: say so and stop.
   - `--merge`: only when the verdict on the current head is `READY`. Use the repository's merge method (merge commits in its history mean `--merge`, anything else `--squash`). Never `--admin`, never with a blocker open, never on the heels of your own `--fix` push before CI has gone green.

## The 15 criteria

**Gates. Each one must be `✅`.**

1. **Conflicts & mergeability** — `mergeable`, the intended base branch, not a draft, not far behind base. Fails on a conflict, a wrong or stacked base, or a draft.
2. **CI & required checks** — every check passes; none pending, failing, cancelled, or skipped; every required check present. Fails when the diff disables a check, adds `continue-on-error`, or narrows trigger paths. `➖` when the repository has no CI, which criterion 3 then has to answer for.
3. **Build, typecheck, lint** — CI runs them and they pass. Reading reveals an obvious break (a missing import, a renamed symbol with stale callers) → fail. The repository has the check but nothing ran it → unverified. No such check configured → `➖`.
4. **Bugs & correctness** — the changed logic holds on the edges: empty, null, zero, negative, unicode, concurrency, ordering, retries. Resources are released, state resets, behavior matches the stated intent, and every caller of a changed signature is updated.
5. **Security & safety** — no secrets, tokens, or private URLs in the diff; inputs validated and escaped; authorization intact on touched endpoints; no new `eval`, raw HTML, shell interpolation, or unsafe deserialization; destructive operations (deletes, drops, `force`, resets, irreversible migrations) guarded and scoped; debug backdoors removed; logs leak nothing.
6. **Data & compatibility** — schema, config, API, and environment changes are backward compatible or ship a tested migration with a rollback path; removed or renamed public fields have every caller updated; new config is documented and defaulted. `➖` when nothing of the kind changed.
7. **Scope & hygiene** — one concern; no unrelated edits; no stray files (build output, `.env`, IDE state, debug scripts, large binaries, lockfile churn); title and body describe the change accurately.

**Quality. A fail is P1 when it can break or mislead, otherwise a follow-up.**

8. **Tests** — new and changed behavior has tests that would fail without the change; tests assert behavior, not implementation; bug fixes carry a regression test; deleted or skipped tests are justified. In a repository with a suite, untested new behavior is a fail.
9. **Error handling** — new failure paths are handled at the right layer with specific, actionable errors; nothing swallowed by empty catches, ignored promises, or optional chaining; external calls get the timeouts and retries the codebase uses elsewhere.
10. **Design fit** — the change lives in the right module and layer; it reuses existing helpers and patterns instead of re-implementing them; no duplication; the public surface stays minimal; no speculative abstraction.
11. **Performance** — no obvious regression on a hot path: N+1 queries, synchronous I/O, unbounded loops or memory, waterfall requests, bundle growth. `➖` when the change is off every hot path.
12. **Code quality & conventions** — matches the surrounding naming, style, and structure; no dead code, debug prints, or commented-out blocks; functions stay focused; repository conventions hold (i18n/RTL parity, accessibility, error-message format, API versioning).
13. **Dependencies** — new or bumped dependencies are justified, minimal, exactly spelled rather than a look-alike, locked by the package manager instead of hand-edited, license-compatible, and free of known advisories. `➖` when none changed.

**Process.**

14. **Review state** — required approvals given (`reviewDecision`), no unresolved review threads, every "request changes" answered rather than dismissed, CODEOWNERS satisfied. `➖` when the repository requires no review.
15. **Docs, rollout & rollback** — user-facing, API, and config changes documented where the repository documents things; migration and release notes present; the change can be rolled back (flag, reversible migration, purely additive); follow-ups recorded. `➖` for an internal change with nothing to document.

## Notes

- **Size.** Past roughly 400 changed lines or 15 files, suggest a split as a follow-up, unless the repository sets its own limit.
- **Your own PRs, or an agent's.** Same rigor. The author's confidence is not evidence.
- **Unverified is a real answer.** When CI is missing, the most useful line in the report is the exact command that closes the gap.
- **Older `gh`.** Without `--json` on `pr checks`, read the plain table; a non-zero exit code means at least one check is not green.
- **GitLab.** `glab mr view <id>` and `glab mr diff <id>` replace the `gh` calls. The checklist and the verdict rule do not change.
