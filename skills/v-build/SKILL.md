---
name: v-build
description: Autonomous feature factory — decompose big features into slices, build each on its own branch, open CI-checked PRs for human review. Never asks questions, never merges, no subagents unless asked.
---

# v-build

Turn "build this" into pushed, CI-checked PRs the user reviews themselves. Fully autonomous end to end: no confirmation gates, no review agents, no merging.

## When to Use

- The user asks to build one feature (any size) or several small features/fixes at once, and the repo ships via PRs.
- The user wants to stay the reviewer: the skill opens PRs and stops.

Do NOT use for a one-line fix (just fix it), or when the user explicitly asked to merge — merging is out of scope for this skill, always, even if the work looks "obviously safe".

## Hard Rules

1. **Never ask the user a question mid-build.** No "should I proceed?", no slice-plan sign-off, no design polls. Make the most reasonable call and record the decision plus the alternatives you rejected in the PR body. The PR body is where questions go to die.
2. **Never merge.** Also never delete remote branches, never push to main, never force-push main. The skill ends at opened, CI-checked PRs plus a report.
3. **No subagents by default.** Do all work inline. Spawn subagents ONLY if the user explicitly asked for them, or the batch is so large inline work would exhaust context (~6+ independent slices) — and say so in the report when you do.
4. **One branch per slice, always based on `origin/main`.** Each PR must be independently reviewable and mergeable. Heavy-overlap work ships as ONE branch with ordered commits (contract slice first), not N tangled branches.
5. **Scoped edits only.** Touch only the files a slice owns. Shared-file changes become a foundation slice or a hunk-level split — never silent cross-slice edits.
6. **Never touch the user's uncommitted work.** If the checkout is dirty, do not stash, discard, or commit it — build in a fresh worktree off `origin/main` instead.
7. **The only acceptable pause** is when proceeding could destroy data or reach outside the repo (credentials, billing, production). Everything else: decide, document, move on.

## Steps

1. **Preflight.** `git fetch origin`. Start from a clean `origin/main` (fresh worktree if the main checkout is busy). Capture the baseline NOW: run the repo's typecheck/lint/build and note pre-existing failures — they are not yours to fix and must not leak into your PRs. Read recent history for the repo's commit style, branch naming, and PR conventions, and follow them.

2. **Size the request.**
   - Batch of small features → units = the features, one branch each, go to step 4.
   - One big feature → decompose (step 3).

3. **Decompose into slices.**
   - Slice along seams that already exist in the codebase: backend endpoint, shared component, screen/flow, data layer — not arbitrary file boundaries.
   - Each slice must be independently buildable + verifiable, have an ownable file set, and fit one focused working session.
   - **Write the contracts FIRST** — API request/response shapes, shared component props, event names, string-table key ranges — in a short written spec referenced by every slice's commit message and PR body. This is what lets separately-built slices plug together without integration hell.
   - If slice B cannot start without slice A, make A a tiny foundation slice built first (its PR body names the dependent PRs), or just build them in order — there are no parallel agents to hide sequencing behind.

4. **Build slices inline, one at a time.** Per slice:
   - Recon the target files and the existing pattern to reuse before writing anything.
   - `git checkout -b <type>/<slug> origin/main` — ALWAYS pass the base explicitly. Never `checkout -b` with no base while standing on the previous slice's branch: that stacks PRs, and after the first merge GitHub reports phantom conflicts.
   - Implement, honoring the repo's own rules (style, i18n/RTL parity, press-feedback conventions — whatever the project enforces).
   - Run slice-scoped verification (typecheck, lint, tests). Judge only NEW failures against the preflight baseline.
   - Commit with the repo's conventional message style; reference the contract spec where relevant.

5. **Integration check.** After all slices: `git checkout -b vbuild-integration origin/main`, merge every slice branch in build order, run the full typecheck/lint/build once over the union. Conflicts here are real conflicts — fix on the owning branch and re-push. Contract breaks between slices surface here, before the user ever sees them. Delete the scratch branch when green.

6. **Open PRs.** Push all branches in one command. One PR per slice, body per this template:

   ```markdown
   ## What
   <one paragraph>

   ## Why
   <the decision + rejected alternatives — this replaces any question we could have asked>

   ## Test plan
   - [ ] <exact commands / scenario to verify>

   ## Reviewer notes
   <risky spots, contract assumptions worth double-checking; for big features: slice order + sibling PR links>

   ## Follow-ups / known tradeoffs
   <pre-existing debt spotted during recon, P2/P3-grade observations, deliberately skipped ideas>
   ```

7. **CI round.** If the repo has CI: poll `gh pr checks` every ~60s, capped at ~5 minutes per batch. Failure caused by your change → fix on the branch, push, let CI re-run. ONE fix round per PR; still failing after that → leave it failing and flag it at the top of the PR body. Failures caused by baseline breakage → note them, don't fix. No CI configured → skip this step.

8. **Report and stop.** Final message: each PR URL with a one-line summary + CI status, the slice order for big features, and every design call you made unilaterally (so the user can veto it in review). Then STOP. No merging, no remote-branch cleanup, no further syncing beyond `git fetch`.

## Using subagents (opt-in only)

Default is inline. Fan out ONLY when the user explicitly asked for parallel subagents, or the batch is 6+ independent slices and inline work would exhaust context. Then:

- Per-agent brief: slice spec + exact file scope + an explicit "do NOT touch these files (another agent owns them)" list + verification commands + report format (decision + why, files changed, verification results).
- All agents work on separate fresh worktrees off `origin/main`; nobody shares a tree.
- Collect each agent's changes as patches, then follow the same flow as above (verify union → branch per unit → PRs). Never let an agent's output branch become the PR branch directly without the union check.

## Notes

- The PR body is your only communication channel: a reviewer should never wonder "why did it do X". If you decided it, it's in a PR body.
- Decomposition quality beats slice count: 3 well-seamed slices beat 6 tangled ones. If you can't write the contracts, you haven't decomposed yet.
- One CI fix round per PR, then stop — a loop that re-litigates nits never ships. The user reviews; unresolved findings become their follow-ups, already listed in the PR body.
- Record project-specific lessons in the project's own memory/notes, not in this skill.
