---
name: workflow
description: "Start work on a ticket ('start ABC-123', a Linear ID or URL) or any task that writes files in a git repo: implement, fix, refactor. Covers the worktree and branch name, TDD slice by slice, conventional commits, the checks that gate done, a code review before pushing, the draft PR, watching CI, and removing the worktree once the work is signed off."
---

Never edit the repo's currently checked-out branch, especially `main`/`master`. Work happens on a new branch in a new worktree, is built slice by slice test-first, and lands as a reviewed draft PR with green CI.

Steps 1–7 run in order, without asking, except where a step says to stop. Cleanup is a separate branch, triggered much later.

## 0. Does this apply?

Yes for anything that writes files in a git repo.

Stay in place for: read-only questions, exploration and search, a single-command chore, a non-git directory, or when I explicitly say to edit in place.

## 1. Settle the branch name first

The branch is `swanncastel/<slug>`, where `<slug>` is short and kebab-case.

1. **Ticket referenced or identifiable** — I mention an ID like `ABC-123`, paste a Linear URL, or the task clearly maps to an existing issue: fetch it with `mcp__linear-server__get_issue` and infer the slug from it, starting with the lowercased ID: `swanncastel/abc-123-fix-login-redirect`.
2. **No ticket** — ask me whether to create one, and wait.
   - Yes → create the Linear issue, then infer the slug from it as in (1).
   - No → infer the slug from the conversation: `swanncastel/fix-login-redirect`.

With a ticket, move it to **In Progress** with `mcp__linear-server__save_issue` before going further — unless it's already there or further along (In Review, Done). The team's status may be named differently; check `mcp__linear-server__list_issue_statuses` for its `started`-type status rather than guessing.

That's the last manual status change. From here the Linear↔GitHub integration moves the ticket off the PR lifecycle (matched by the ticket ID in the branch name) — never set In Review or Done yourself.

Keep the ticket text in context. Step 5 hands it to the review's Spec axis, which has no way to fetch it on its own.

## 2. Enter the worktree

Use `EnterWorktree` with the slug from step 1 as `name`, within 64 characters.

The tool picks its own branch name, so the first command inside the worktree, before any commit, renames it to step 1's name:

```
git branch -m swanncastel/<slug>
```

Then check that `git branch --show-current` prints `swanncastel/<slug>`.

To delegate, enter and rename the worktree yourself first, then launch the `Agent` in it. Open its prompt with "Invoke the `workflow` skill" — a subagent doesn't inherit the skills you loaded — followed by the worktree path, and have it `EnterWorktree` with that `path` if its working directory isn't there.

Never fall back to `git worktree add`. It ignores `.worktreeinclude`, so the worktree comes up without the gitignored files it lists.

## 3. Implement in vertical slices, test-first

Invoke the project's own `tdd` skill if the repo has one — it defers to the repo's testing conventions — otherwise `mattpocock-skills:tdd`, and follow it for the whole implementation. It is the reference for what a good test is, where the seams are, and the rules of the red → green loop.

Before the first slice, present two things and **stop**:

- **The slices** — the feature cut into vertical slices, in the order you'll build them. A slice is one seam, one test, one minimal implementation: a tracer bullet, not a layer.
- **The seams under test** — tdd writes no test at an unconfirmed seam, so confirming them here is what stops the question being re-asked every cycle.

Then run the loop per slice, without asking between slices:

1. Red — the failing test.
2. Green — only enough code to pass it.
3. Commit the slice (step 4's format).

Refactoring is not part of this loop. It belongs to the review in step 6.

Let what a slice teaches you reshape the ones still ahead. If the plan stops matching the code, say so and re-cut it rather than forcing the original list.

## 4. Commit as you go

Conventional Commits, with the Linear ID as a bare suffix on the subject line — no brackets, no parens:

```
fix(auth): redirect to intended page after login ABC-123
```

- `feat` / `fix` / `chore` / `refactor` / `docs` / `test`, optional scope in parens.
- No ticket → no suffix, just the conventional subject.
- Body is optional and explains _why_, not what.
- One commit per slice, plus any logical chunk in between. Don't ask first.

## 5. Verify

**Typecheck**, **lint + format**, and **tests** all pass on the changed project — the full suite, or at minimum the tests covering the change. This step is done when each of the three has either passed or been reported to me with its real output.

**Resolve each against the project's own scripts. Don't assume a tool.** Read the task manifest first — `package.json` `scripts`, then `Makefile` / `justfile` / `Taskfile.yml` / `pyproject.toml` / `Cargo.toml`, plus any CI workflow showing the canonical commands — and run the matching script with the project's own runner. Prefer one script that covers a whole type (a `check` that runs lint + format) over calling the tool directly.

- **Monorepo**: run the scripts of the package(s) actually changed, not the whole workspace, unless only a root script exists.
- No matching script → fall back to what the config implies: `tsconfig.json` → `tsc --noEmit`; an eslint/biome/prettier config → that tool on the changed files.
- No script _and_ no config → skip that check, and say which one you skipped and why. Don't invent a command.

A failing check gets fixed, or gets reported plainly as failing. Neither one is silent.

## 6. Review before pushing

Invoke the `mattpocock-skills:code-review` skill. Give it both inputs it needs up front, so it asks for neither:

- **Fixed point**: the default branch on the remote. Resolve it, never assume `main`: `git symbolic-ref --short refs/remotes/origin/HEAD`.
- **Spec**: the Linear ticket text from step 1, pasted in. The repos carry no `docs/agents/issue-tracker.md`, so handing the ticket over explicitly is what makes the Spec axis work at all.

This is the refactoring stage the tdd loop deferred. Act on the findings: fix what's worth fixing, and tell me which findings you're leaving and why. Any change made here sends you back through step 5 before pushing.

## 7. Push and open a draft PR

Once steps 5 and 6 are clean: push the branch, open a **draft** PR, hand back the link.

- Link the Linear issue in the PR body when there is one.
- Carry the review findings you chose not to fix into the PR body, under a heading that flags them for a second opinion.
- Draft, not ready-for-review. I promote it myself.

An explicit hold ("wait before pushing", "don't push yet") overrides this step and stays in force until I literally say to push — a later task instruction doesn't lift it.

## 8. Watch CI and fix it

Poll the GitHub Actions run for the branch (`gh run watch`, `gh run list --branch <branch>`). On failure, pull the failing job's logs, fix the cause, push again. Report when it's green, with the run URL.

`gh run watch --exit-status` exits 0 on a **cancelled** run, and a new push cancels the one in flight. Before reporting green, check the conclusion belongs to the final commit: `gh pr checks <pr>`, or `gh run list --branch <branch> --json databaseId,status,conclusion,headSha`. For `pull_request` runs `headSha` is GitHub's ephemeral merge commit, so identify the tested commit with `gh api repos/<owner>/<repo>/actions/runs/<id> --jq .head_commit.message`.

Stop and tell me what's failing if the same job fails around three times, or if the fix isn't obvious. Thrashing is worse than handing it back.

## Hand-back

Report the worktree path and the branch name. Leave the worktree in place.

## Cleanup — only on my signal

Remove the worktree once I say the work is finished: "done", "merged", "ship it", "clean up", or the branch is merged / the PR closed. A finished task is not that signal.

Check before removing, always:

```
git -C <path> status --porcelain
git -C <path> log --branches --not --remotes
```

Uncommitted changes or unpushed commits → tell me what would be lost and wait for my go-ahead. `--force` only when I ask for it.

Then prefer `ExitWorktree`; manual fallback from the main checkout: `git worktree remove <path>`, then `git worktree prune`.

Last, freshen the default branch in the main checkout. Resolve it as in step 6, then:

- Main checkout is on it → `git pull --ff-only`.
- On another branch → `git fetch origin <default>:<default>`, which fast-forwards it without switching branches.

Never check out or stash to get there. If it won't fast-forward — local commits on the default branch, or a dirty tree in the way — tell me and leave it as is; no merge, no rebase.

Then delete the local branch only if its work is already on the default branch; otherwise it stays.

- `git branch -d <branch>` succeeds → it was merged, done.
- It refuses → check `gh pr view <branch> --json state`. `MERGED` means a squash or rebase merge left different commit hashes on the default branch, so `git branch -D <branch>` is safe, provided the earlier check found no unpushed commits.
- Anything else (no PR, PR open or closed unmerged) → keep the branch.
