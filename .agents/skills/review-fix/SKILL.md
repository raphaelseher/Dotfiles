---
name: review-fix
description: "Implement the findings of the latest /review round in .agent/reviews/ and record what was done in round-N.fixes.md, so /review continue can verify the fixes. Use when the user runs /review-fix or asks to fix the findings of a review round."
---

Implement the findings of the latest code review round.

## Arguments

Optional thread dir name, written after the skill or command name. Otherwise use the newest thread in `.agent/reviews/` whose `target.md` has `branch:` equal to the current branch (`git branch --show-current`), else the newest thread.

## Steps

1. Find the thread, then its highest `round-N.md`. Read it fully. If a `round-N.fixes.md` already exists, tell the user and stop unless they asked to redo it.
2. Treat the Findings and Fix Queue as a checklist. Fix in priority order: P0, P1, P2. Include P3 only if quick and safe.
3. If a finding is invalid, already fixed, or not possible right now, say why briefly and continue.
4. Treat "Human Reviewer Callouts (Non-Blocking)" as informational only. Do not turn them into fix tasks.
5. Follow fail-fast error handling: do not add local catch/fallback recovery unless the scope is an explicit boundary that can safely translate the failure. If you add or keep a `try/catch`, explain the failure mode and either rethrow with context or return a boundary-safe error. JSON parsing must fail loudly.
6. Run relevant tests/checks for the touched code where practical.
7. Do not commit unless the user asks.
8. Write `<thread-dir>/round-N.fixes.md` with one entry per finding ID, in this form:

```
- F1: fixed | skipped | invalid: <one-line reason>; files: <paths touched>
```

   Do not edit `round-N.md` or `target.md`.

9. End with: fixed items, skipped/invalid items (with reasons), and verification results. Then tell the user to run `/review continue` to verify the fixes.
