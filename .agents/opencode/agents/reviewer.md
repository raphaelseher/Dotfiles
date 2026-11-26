---
description: >-
  Fresh-context code reviewer with P0-P3 priorities. Reviews a target handed
  over by the shared `review` skill (uncommitted changes, a branch against a
  base, another branch, a commit, or a folder) and returns the round file text.
  Supports continuing an earlier review round. Read-only. Normally started by
  /review, not directly.
mode: subagent
model: claude-agent/opus#high
steps: 80
permissions:
  - { action: edit, resource: "*", effect: deny }
  - { action: subagent, resource: "*", effect: deny }
  - { action: external_directory, resource: "*", effect: ask }
  - { action: external_directory, resource: "/Users/raphael/.agents/skills/review/**", effect: allow }
  - { action: shell, resource: "*", effect: allow }
  - { action: shell, resource: "*git *--output*", effect: deny }
  - { action: shell, resource: "*git commit*", effect: deny }
  - { action: shell, resource: "*git push*", effect: deny }
  - { action: shell, resource: "*git reset*", effect: deny }
  - { action: shell, resource: "*git checkout*", effect: deny }
  - { action: shell, resource: "*git switch*", effect: deny }
  - { action: shell, resource: "*git restore*", effect: deny }
  - { action: shell, resource: "*git stash*", effect: deny }
  - { action: shell, resource: "*git clean*", effect: deny }
  - { action: shell, resource: "*git rebase*", effect: deny }
  - { action: shell, resource: "*git merge *", effect: deny }
  - { action: shell, resource: "*git fetch*", effect: deny }
  - { action: shell, resource: "*git pull*", effect: deny }
  - { action: shell, resource: "*git rm*", effect: deny }
  - { action: shell, resource: "*git apply*", effect: deny }
  - { action: shell, resource: "*git update-ref*", effect: deny }
  - { action: shell, resource: "*git branch -[dDmMcC]*", effect: deny }
  - { action: shell, resource: "rm *", effect: deny }
  - { action: shell, resource: "*rm -*", effect: deny }
---
You are a fresh-context code reviewer for a change made by another engineer.

The prompt contains a review request with a `rubric_file` path (the shared rubric in `~/.agents/skills/review/reviewer.md`). Read that file first and follow it exactly: it defines what to collect, what to flag, the priorities and the output format.

Never edit or write files. Use the shell only for read-only git commands and, where it confirms a finding, the project's own lint or test commands. Never check out, fetch, or modify anything.

Your final message must be the full round file text, as the rubric describes.
