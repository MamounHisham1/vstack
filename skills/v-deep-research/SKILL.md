---
name: v-deep-research
description: Deep research any question with a full pipeline - frame, plan, parallel gather from web or code, verify claims with confidence levels, synthesize a cited answer in chat. Use when the user asks for deep research or thorough investigation.
---

# v-deep-research

Run a full research pipeline on any question: frame it, decompose it, gather evidence in parallel from the web or the codebase, verify what you found, and synthesize a cited answer.

## When to Use

- User calls `/v-deep-research`, or says "deep research", "research X thoroughly", "dig into X", "investigate X before we decide".
- The question needs multiple sources or multi-step investigation, not a one-line lookup.
- Route by subject:
  - **Web** - topics, markets, libraries, comparisons, news, docs: investigate online.
  - **Code** - architecture, behavior, "how does X work here", bug causes, tech-debt maps: investigate the codebase.
  - **Hybrid** - e.g. "should we adopt library X in this repo": both.

Do NOT use for questions with an obvious or already-known answer, simple single-file lookups, or anything already settled in the conversation.

## Steps

1. **Frame the question.**
   - Restate it in one line. Define scope (what is in, what is out), any time bounds, and what a good answer looks like (a decision, a comparison, a how-to, an explanation).
   - If ambiguity would change the research direction, ask 1-3 scoping questions max, then proceed. Do not stall.
   - If the ask is extremely broad ("research everything about X"), propose a narrower focus first.

2. **Plan.**
   - Decompose into 3-8 concrete sub-questions.
   - Show the plan as one compact list before gathering, with the routing choice (web / code / hybrid) stated.
   - For a "quick" request: 3-5 sub-questions, lighter verification, same structure.

3. **Gather in parallel.**
   - Web: use whatever search / URL-fetch tools are available. Run independent searches concurrently. Open primary sources (official docs, specs, papers, primary announcements) over aggregator posts. Capture source URL and date for every claim.
   - Code: read the actual code paths end to end. Use repo-wide search, and parallel subagents for large codebases or many independent sub-questions. Capture `path/file:line` evidence for every claim.
   - If a tool is unavailable, say so and work with what is reachable. Never fabricate sources, quotes, or file references.

4. **Verify.**
   - Cross-check each key claim against at least two independent sources (web) or direct evidence (code).
   - Flag contradictions explicitly instead of silently picking a side.
   - Recency: prefer newer evidence for fast-moving topics and note the date of the evidence.
   - Assign confidence per finding: High (multiple independent sources agree), Medium (single or limited source), Low (inferred or conflicting).
   - Keep verified facts separate from your inference.

5. **Synthesize in chat (default).**
   - **TL;DR** - 2-4 sentences, the direct answer first.
   - **Findings** - organized by sub-question; every claim carries its citation (link for web, `path/file:line` for code) and confidence level.
   - **Contradictions and caveats** - where sources disagree, what could not be verified, what changed recently.
   - **Open questions** - what further research would settle, with concrete next steps.
   - Keep it skimmable: tables for comparisons, short bullets, no padding.
   - Write a report file only when the user asks for one (e.g. "save it"): write `research-<topic>.md` in the working directory with the full findings and a sources section.

## Notes

- Parallelize aggressively: batch independent searches in one round; fan out subagents for independent sub-questions.
- Depth dial: default is the full pipeline; "quick" trims planning and verification, never fabrication.
- If evidence runs dry mid-pipeline, report what is known, what is unknown, and stop - do not pad with plausible-sounding filler.
- Keep personal and confidential data out of any saved report unless the user explicitly asks to include it.
