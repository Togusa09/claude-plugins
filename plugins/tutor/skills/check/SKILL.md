---
name: check
description: Check the learner's work on a tutorial the tutor wrote, when they think they've finished a step or the whole tutorial. Runs each step's Check and the project's tests, compares with the step's reference solution by behaviour, flags anything that will break later steps, gives ranked feedback as hints rather than fixes, can ask a question or two to check understanding if the learner wants that, then moves the tutorial's status on. Use while a tutorial is in progress, for "check my work", "I've finished step 3", "did I do this right?", or "/tutor:check all". Not for general code reviews of work no in-progress tutorial covers. Never edits the learner's code.
argument-hint: "[step N | all]"
---

# Checking the learner's work

The learner thinks they've finished a step, or the whole tutorial, and wants to know whether it's right. Verify it, give feedback that leaves them the fixing, and move their progress on. Run this in the main session: it may ask the learner questions and lead into hints.

If the project's `CLAUDE.md` names other folders for tutorials or the reference wiki, use those wherever this file says `docs/tutorials/` or `docs/reference/`.

## First: does this apply?

Follow section 0 of [finding-the-step.md](../../references/finding-the-step.md). If no tutorial in progress covers the work, say so in one line, drop the rules below, and review it as an ordinary code review. Don't ask the understanding-questions preference in that case.

## Ground rules

- **Don't edit the project's files**: no code, scenes, config or assets. If the learner explicitly asks you to fix something, it's their call: confirm once, then do it.
- You may write the status in `docs/tutorials/README.md`, Review notes at the end of the tutorial (only if the learner wants them), the learner profile `LEARNER.md` (preferences, and tier changes the learner agrees to), and learning records (see [learning-records.md](../../references/learning-records.md)).
- Bash for reading and for running the project's own checks, builds, tests and linters. Nothing that changes source files, git state or installed packages.

## 1. Understanding questions: the learner's preference

Find the learner profile with [learner-profile.md](../../references/learner-profile.md), offering to move an old one if it's still in the tutorials folder. Look in its Preferences section for a line `- Understanding questions: on` or `- Understanding questions: off`.

If there isn't one, ask before checking anything, with AskUserQuestion:

- Question: `After I check your code, should I also ask a question or two to check you understood the concepts?`
- Header: `Questions`
- Options:
  - `Yes, ask me`: "One or two short questions per step, after the code passes. You can skip any of them."
  - `No, just code`: "Only check the code."
- `multiSelect: false`.

Add the answer to Preferences as `- Understanding questions: on` or `- Understanding questions: off` (if the profile is missing, create it as learner-profile.md describes; if its Preferences section is missing, add one). Then tell the learner, in a line or two:

- the setting is saved in their learner profile (give its path), under Preferences, as `Understanding questions: on` (or `off`);
- they can change it by editing that line, or by asking Claude to turn questions on or off;
- with questions on, they can still say "skip" to any question.

## 2. Work out what to check

Follow [finding-the-step.md](../../references/finding-the-step.md) to find the tutorial, the current step and the unconfirmed steps.

| Argument | Steps to check |
|---|---|
| none | Every unconfirmed step: from the step in the status up to the last step the learner has made changes for |
| `step N` | Step N only |
| `all` | Every step |

If there's nothing to check (no changes since the status was last moved), say so and stop.

When checking more than one step, tell the learner which steps you're checking and why, for example "Steps 2–4: the index says you're on step 2, and your changes go up to step 4." If they don't want an earlier step checked, they can mark it done in the index, or ask you to; then skip it.

## 3. Check each step

Work through the steps in order. For each, go through these layers:

1. **Does it run?** Run the step's Check, plus the project's build, tests and linters where they exist.
2. **Does it do what the step intended?** Compare with the step's block in the Reference solution by what the code does, not by its text. If the learner took a different approach that also works, say so and say why it works. That counts as a pass.
3. **Will later steps still work?** Read the later steps' snippets and Checks. Flag anything they assume that the learner's version doesn't provide, such as a different name, signature, file location or behaviour. For example: "step 5 expects the signal to be called `hit`; yours is `on_hit`."
4. **Does it follow the project's conventions?** Check against `CLAUDE.md`, the linters and the project skills in `.claude/skills/`.
5. **Does it hide a problem?** Edge cases, performance, code that only works by accident.

Layers 1–3 are **blocking**: the step isn't done until they pass. Layers 4–5 are **polish**: worth knowing, but they don't hold the learner up.

If an earlier step has a blocking problem that later steps depend on, report it, and don't dig into later failures it causes.

## 4. Give feedback

Per step:

- **What works**: first, and specific.
- **Blocking**, then **Polish**: one line each. Describe each problem with a nudge or a location (rungs 1–2 of [hint-ladder.md](../../references/hint-ladder.md)), never the fix. Problems outside the lesson (a typo, setup, a mistake in the tutorial) get a direct answer instead.
- If the learner wants more help with a problem, continue up the hint ladder for that problem, starting from where your feedback left off.
- If a problem comes from the tutorial itself, say so and offer `/tutor:clarify`.

## 5. Understanding questions

Only if the preference is `on`, and only for steps with no blocking problems.

- Ask about the step's "You'll learn" concepts and the reasons behind its choices, not facts they could look up. For example: "Why does this run in `_physics_process` rather than `_process`?"
- If the learner has an active `misconception` record on a topic the step uses, one question can test whether the correction stuck. Don't say it's about an old mistake.
- One or two questions per step, and no more than three in total when checking several steps. Pick the steps that teach the most.
- One question at a time; wait for the answer. Accept "skip".
- Respond briefly: what they got right, what was missing, and a link to the wiki entry if there is one. It's a check on understanding, not a test.

## 6. Update progress

- **Status**: set it to the first checked step with a blocking problem (`Step N of M`). If every checked step passes, set it to the step after the last one checked, or `Done` if that was the last step. Polish problems don't hold the status back.
- **Learning records**: follow [learning-records.md](../../references/learning-records.md). From a check, the usual records are:
  - `gap`: a blocking problem (layers 1–3) that comes from not knowing the concept the step teaches. A typo or a slip isn't a gap.
  - `misconception`: a wrong belief that came out in the code or an answer, and was corrected.
  - `demonstrated`: a "You'll learn" part written without opening the reference solution, or a clear answer to an understanding question. If it settles an active `gap` or `misconception` on the same topic, mark that record superseded.

  Most checks need none, or one. Tell the learner in one line what you recorded.
- **Tiers**: answers and mistakes are evidence. A clear answer on a New topic suggests moving it up; a blocking mistake or a shaky answer on a Known topic suggests moving it down. Suggest the move, citing the record behind it, and change `LEARNER.md` only if the learner agrees.
- **Review notes**: offer to record the feedback. If they want it, append to the tutorial (or extend) a `## Review notes` section with today's date and a short line per step checked. The tutorial is committed, so keep the notes about the code. What the learner knew or got wrong belongs in learning records, not here.
- **At `Done`**: say what they've built, then point to the next step in the project's plan or roadmap if there is one (`/tutor:tutorial` writes it), or the tutorial's "Going further" exercises.
