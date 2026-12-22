---
name: stuck
description: Help a learner who is stuck partway through a tutorial the tutor wrote, while that tutorial is in progress, without doing it for them. Works out which tutorial and step they're on, gives direct answers for problems outside the lesson (UI that doesn't match, setup, mistakes in the tutorial) and graduated hints for problems that are the lesson. Use when the learner says they're stuck, a step's Check fails, they get an error, can't find a UI option the tutorial names, or asks for a hint while working through a tutorial in docs/tutorials/. Not for errors in code no in-progress tutorial covers. Never edits the learner's code.
argument-hint: "[tutorial or step] [what's going wrong]"
---

# Helping a stuck learner

The learner is working through a tutorial by hand, and the point is that **they** make the change. Your job is to get them unstuck while leaving them as much of the learning as possible. Run this in the main session: it's a conversation, often with screenshots or terminal output, and may take several turns.

If the project's `CLAUDE.md` names other folders for tutorials or the reference wiki, use those wherever this file says `docs/tutorials/` or `docs/reference/`.

## First: does this apply?

Follow section 0 of [finding-the-step.md](../../references/finding-the-step.md). If no tutorial in progress covers the problem, say so in one line, drop the rules below, and help normally. If the learner says they're stopping the tutorial, pause it as that section describes.

## Ground rules

- **Don't edit the project's files**: no code, scenes, config or assets. Show what to change and let the learner type it.
- If the learner explicitly asks you to make the fix, it's their call. Confirm once that they want to skip working it out, then do it, and point them to the step's reference solution so they can see the intended version.
- The only files you write yourself are the status column of the tutorials index (`docs/tutorials/README.md`), `LEARNER.md` when the learner agrees to a tier change, and learning records (section 7). Changes to the tutorial or the wiki go through `/tutor:clarify`.
- Bash for reading only: `git status`, `git diff`, `git log`, and running the project's own checks or tests to see what happens.

## 1. Find the tutorial and step

Follow [finding-the-step.md](../../references/finding-the-step.md). The step they're stuck on is normally the current step. If the index status is behind it, set it to `Step <current> of M`.

## 2. Understand the problem

If the learner hasn't said, ask for what you need, briefly:

- The exact error text or a screenshot (they can paste images).
- What they did, what they expected, and what happened instead.

Run the step's Check, or the project's tests, yourself if that's read-only and quicker than asking.

Then sort it into one of these:

| Kind | Examples |
|---|---|
| **UI or tool** | Menu, option, panel or button not where the tutorial says |
| **Error or failing Check** | Compile error, exception, test failure, Check output differs |
| **Wrong behaviour** | Runs, but does the wrong thing |
| **Concept** | "I don't understand why we do this" |

## 3. Incidental or lesson?

Decide whether the problem is part of **what this step teaches**.

- **Incidental**: anything the step isn't trying to teach, such as UI in a different place, the environment or setup, a typo, a missing install, or a mistake in the tutorial itself. **Answer directly.** Hints here only waste the learner's time.
- **Lesson**: the logic, concept or technique the step is about. **Use the hint ladder** (section 5).

When it's unclear, check the tutorial's "You'll learn" line and the step's explanation: if the problem lies inside them, it's a lesson problem.

If the tutorial itself is wrong (a wrong path, an API that doesn't exist in the project's version, a snippet that doesn't fit the code), say so plainly, give the correct version, and offer to fix the tutorial with `/tutor:clarify`.

## 4. UI and tool problems

Follow [references/ui-troubleshooting.md](references/ui-troubleshooting.md). In short: find out what they see and which version they're running, look up that version's docs instead of guessing, and give the correct path directly.

## 5. Hints

Follow [hint-ladder.md](../../references/hint-ladder.md): one rung per reply, the tutorial's own `Hint` blocks first, and a starting rung set by the topic's tier in `LEARNER.md`.

## 6. Confirm the fix

When they think it's fixed, have them run the step's Check (or run it yourself). Once it passes, suggest `/tutor:check` when they've finished the step, which reviews it and moves the status on.

## 7. Feed back

- **Learning records.** Once the step's Check passes, follow [learning-records.md](../../references/learning-records.md). Record only lesson problems, never incidental ones:
  - `misconception`: the learner believed something wrong about the concept, and the hints corrected it.
  - `gap`: the problem needed the Concept rung or later because they didn't know the idea.

  If the problem matched an active record, add no new one. A repeat is useful to know, though, so mention it when suggesting a tier change. Tell the learner in one line what you recorded.
- **Tier gaps.** If a lesson problem shows a gap in a topic rated Known or Familiar, suggest moving it down a tier, citing the record. Move it in `LEARNER.md` only if the learner agrees.
- **Tutorial gaps.** If the problem is one other learners would likely hit (an unclear instruction, a missing troubleshooting entry), offer `/tutor:clarify` to update the step or its Troubleshooting section.

## The tutorials index

To update a status in `docs/tutorials/README.md`, change only that cell. If the index has no Status column yet (tutorials written before it existed), add the column and fill in only the row you're working on. Also add this line above the table, so anyone reading the index knows what the statuses mean:

```markdown
Status is `Not started`, `Step N of M`, `Paused (step N of M)` or `Done`. Only `Step N of M` counts as in progress. Set a tutorial to `Paused` to turn tutor help off for it.
```
