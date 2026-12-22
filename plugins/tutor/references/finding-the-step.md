# Finding the tutorial and step

Used by the `stuck`, `check` and `clarify` skills to work out where the learner is.

If the project's `CLAUDE.md` names other folders for tutorials, use that folder wherever this file says `docs/tutorials/`.

## The status in the index

`docs/tutorials/README.md` lists each tutorial with a Status:

- `Not started`
- `Step N of M`: steps before N are done (checked, or marked done by the learner), and step N is the one they're on. **Only this status means "in progress".**
- `Paused (step N of M)`: the learner has stopped working through it, for now or for good. Tutor rules don't apply to it.
- `Done`

The status is a **starting guess**. Always confirm it against the code. Each skill says when it updates the status; don't move it forward here.

## 0. Does the skill apply?

The `stuck` and `check` skills restrict what Claude does (hints instead of fixes, tutorial-style reviews), so they only apply while the learner is actually working through a tutorial.

- **The learner asked for it**: they typed the skill's command, named a tutorial or step, or asked for tutorial help ("give me a hint for step 3"). The skill applies. If the tutorial they mean is `Paused`, ask whether to resume it; if yes, set it back to `Step N of M`.
- **Claude loaded it unasked**, from a general request such as "this is throwing an error" or "check my code". The skill applies only if a tutorial is in progress (`Step N of M`) **and** the request is about files that tutorial covers (its "Files you'll touch", or files changed for it). Otherwise, say in one line that no tutorial covers this, and help normally, fixing code if that's what's asked.

**Pausing.** If the learner says they're stopping, pausing or giving up on a tutorial, set its status to `Paused (step N of M)` and tell them tutor help is off for it until they resume, either by running `/tutor:stuck` or `/tutor:check` on it or by asking Claude to resume it.

## 1. Which tutorial

1. The one the skill's argument names.
2. Otherwise, the one the index marks `Step N of M`. If more than one is, ask which.
3. Otherwise, the newest file in `docs/tutorials/`.

Read the whole tutorial, so you know each step's files, snippets, Hints and Check. Read the learner profile too, found with [learner-profile.md](learner-profile.md). If an old profile is still in the tutorials folder, offer to move it, as that file describes, unless this skill run has already asked.

## 2. What the learner has done

Look at both uncommitted and committed work since the tutorial was added:

- `git status` and `git diff` for uncommitted changes.
- `git log --format=%h --diff-filter=A -- <tutorial>` gives the commit that added the tutorial. `git diff <that commit>` shows everything since, committed or not, and `git log --oneline <that commit>..` shows the learner's commits.

Compare with each step's "Files you'll touch", snippets and Check.

## 3. Which step

- **Current step**: the first step whose changes are missing or incomplete.
- **Unconfirmed steps**: steps that have changes, but come at or after the step in the status (steps the learner did without them being checked or marked done). The `check` skill checks these.

If the evidence and the learner's own words disagree, believe the learner, but mention what you saw: a skipped or half-done step is a common cause of trouble later. If you still can't tell, ask.
