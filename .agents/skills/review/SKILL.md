---
name: review
description: "Code review with a fresh-context reviewer subagent and P0-P3 priorities. Reviews uncommitted changes, the current branch against a base, another branch, a commit, or a folder, and writes round files under .agent/reviews/. `continue` starts the next round, which verifies the fixes from /review-fix. Use when the user runs /review or asks for this review loop."
---

You are launching a code review. You do **not** review anything yourself and you do **not** fix anything. Your job is to find out what to review, hand a precise request to a fresh-context reviewer subagent, write its report to disk, and summarise the result.

The rubric the reviewer follows is `reviewer.md` in this skill's directory. Use its absolute path as `rubric_file` (in a standard install, `~/.agents/skills/review/reviewer.md` with `~` expanded).

## Arguments

The arguments are whatever the user wrote after the skill or command name, e.g. `/review uncommitted`. They may be empty.

## Step 0: Gather repository facts (read-only)

Run these and treat the output as ground truth:

- `git rev-parse --is-inside-work-tree`
- `git branch --show-current`
- `git rev-parse HEAD`
- default branch: `git symbolic-ref --short refs/remotes/origin/HEAD` without the `origin/` prefix. If that fails, use `master` if it exists, else `main`.
- `git status --porcelain`
- `git branch --list --format='%(refname:short)'`
- `git log --oneline -n 10`
- timestamp: `date +%Y%m%d-%H%M`
- existing review threads: list the directories in `.agent/reviews/` (newest first). For each, note the highest `round-N.md`, its `verdict:` line, and the `branch:` and `kind:` lines of its `target.md`.

## Step 1: Decide the mode and target

If the arguments are empty, ask the user with your question tool. Interpret non-empty arguments like this:

- `continue [thread-dir-name]`: continue mode (see below). Without a name, use the newest thread whose `branch:` matches the current branch; if none matches, use the newest thread.
- `uncommitted`: target kind `uncommitted`.
- `branch <base>`: current branch against `<base>`.
- `other <branch> [base]`: another branch (not checked out) against `base` (default: the default branch).
- `commit <sha>`: a single commit.
- `folder <paths...>`: snapshot review of the given paths.
- `custom <instructions>`: target kind `custom`, with the instructions as `focus`.
- Anything else (or text after the target words): extra **focus** instructions for the reviewer. If the text is only focus, still ask what to review.

Questions to ask when the target is not fully given (one question at a time, recommended option first and marked):

1. **What should be reviewed?** Options:
   - **Continue an earlier review**: only offer this when a thread exists (list the 1-3 most relevant threads, preferring ones whose `branch:` equals the current branch; say the dir name and its last verdict).
   - **Uncommitted changes** (staged, unstaged, untracked): recommend this first when `git status --porcelain` is non-empty.
   - **Current branch against a base branch**: recommend this first when the work tree is clean and the current branch is not the default branch.
   - **Another branch** (complete branch, not checked out).
   - **A specific commit**: only if the user asked; otherwise omit to keep the list short.
2. If *against a base branch*: **which base?** Options: the default branch first, then other local branches. Then ask whether to include local (uncommitted) changes only if the work tree is dirty.
3. If *another branch*: **which branch?** Offer local branches except the current one. Then ask for the base (default branch first).

If something is invalid (not a git work tree, branch doesn't exist, nothing to review) say so and stop. If the work tree is clean and the user chose `uncommitted`, say there is nothing to review and stop.

## Step 2: Resolve the facts yourself (read-only git, no checkout)

- `uncommitted`: `base` = HEAD SHA.
- `branch <base>`: `merge_base` = `git merge-base HEAD <base>` (if `<base>` doesn't exist locally, try `origin/<base>`); `head` = `HEAD`.
- `other <branch> <base>`: `merge_base` = `git merge-base <base> <branch>`; `head` = `<branch>` (local, else `origin/<branch>`); record the head SHA with `git rev-parse`.
- `commit <sha>`: verify with `git rev-parse --verify <sha>^{commit}`.
- `folder`: verify the paths exist.

Never run `git checkout`, `git fetch`, `git switch`, or anything that changes refs or the work tree.

## Step 3: Set up the thread

**New review**: choose a slug from the target, e.g. `<current-branch>-vs-<base>`, `<branch>-vs-<base>`, `uncommitted-<current-branch>`, `commit-<short-sha>`, replacing `/` and spaces with `-`. Thread dir: `.agent/reviews/<timestamp>-<slug>`. Create it, then write `<thread-dir>/target.md` with these lines (and nothing else):

```
kind: uncommitted | base-branch | branch | commit | folder | custom
branch: <current branch at creation>
base: <base branch or empty>
head: <head ref or empty>
merge_base: <sha or empty>
include_local_changes: true | false
paths: <folder paths or empty>
focus: <extra focus text, single line, or empty>
created: <timestamp>
```

Round number is `1`.

**Continue**: read `<thread-dir>/target.md`. Find the highest `round-N.md`. The new round is `N+1`. If `round-N.fixes.md` does not exist, tell the user they haven't run `/review-fix` (or fixed things by hand) and ask whether to continue anyway; proceed only if they say yes. Append any new focus text to the `focus:` line of `target.md`. If the target is `uncommitted`, `branch`, or `other`, re-resolve `HEAD` for the request but keep the recorded `merge_base`.

## Step 4: Launch the reviewer

Start a subagent with a fresh context, in the foreground, and wait for it:

- **Vibe**: the `task` tool with `agent: "reviewer"`.
- **opencode**: the subagent tool with agent `reviewer`.
- **Claude Code**: the Agent tool with the general-purpose agent.
- **Any other harness**: whatever fresh-context subagent it offers.

If you cannot start a subagent, say so and stop. Do not review in your own context instead.

Pass a prompt containing this request block and nothing that restates the rubric (the reviewer reads it from `rubric_file`):

```
You are a fresh-context code reviewer. First read rubric_file and follow it exactly.
Do not edit or write any files. Your final message must be the full round file text.

mode: new | continue
rubric_file: <absolute path of reviewer.md>
thread_dir: <thread-dir>
round: <n>
target:
  kind: <kind>
  current_branch: <branch>
  base: <base>
  head: <head ref>
  head_sha: <sha>
  merge_base: <sha>
  include_local_changes: <true|false>
  paths: <paths>
focus: <focus text or empty>
previous_round_file: <thread-dir>/round-<n-1>.md        (continue only)
previous_fixes_file: <thread-dir>/round-<n-1>.fixes.md  (continue only, if it exists)
```

## Step 5: Write the round file

Write the reviewer's final message to `<thread-dir>/round-<n>.md` exactly as returned. If the reviewer wrapped it in a code fence or added text before the `---` front matter or after the callouts section, strip only that wrapper. If the reply has no front matter with a `verdict:` line, do not write the file: say the reviewer failed and show what it returned.

## Step 6: Report

Do not start fixing and do not re-review. Print, concisely:

- the verdict, and open counts per priority (P0 to P3),
- the Fix Queue, one line per finding with its ID, priority, and `file:line`,
- the Human Reviewer Callouts that apply,
- the path of the round file and the thread dir,
- the next step: `/review-fix` to implement the fixes, then `/review continue` to verify them. If the verdict is `correct`, say the loop is done.
