---
name: clarify
description: Make a targeted update to one step of a tutorial the tutor wrote, or one reference wiki entry, when the learner wants more explanation or a step turned out to be wrong. Asks what was unclear, then has the tutor agent rewrite just that part in place. Use for "explain step 3 better", "I don't get why step 2 does that", "the menu in step 4 doesn't exist", "add more on quaternions to the wiki", or when /tutor:stuck finds a mistake in a tutorial.
argument-hint: <tutorial step | wiki topic> [what was unclear]
---

# Clarify a tutorial step or wiki entry

This makes a small, targeted change: one step or one wiki entry, rewritten in place. The tutorials live in git, so the learner sees exactly what changed with `git diff`. Don't add callouts or "updated" markers.

The tutor agent does the writing, because its rules cover what it may write, the wiki's conventions and link checking. Your part is to work out what to change and why.

If the project's `CLAUDE.md` names other folders for tutorials or the reference wiki, use those wherever this file says `docs/tutorials/` or `docs/reference/`.

## The tutor agent's name

This skill ships in the `tutor` plugin, so the agent is registered as `tutor:tutor`. Use that as the `subagent_type`. If that name isn't in the Agent tool's list of agent types, use the listed type whose name ends in `tutor`. If none is listed, tell the user the tutor agent isn't installed and stop.

## 1. Find the target

- **A tutorial step**: the step the argument names. If it doesn't name one, use the learner's current step, found with [finding-the-step.md](../../references/finding-the-step.md).
- **A wiki entry**: find it in `docs/reference/README.md`. If there's no entry for the topic, the target is a new entry, linked from the tutorial step that needs it.

If this follows `/tutor:stuck` in the same conversation, the target and reason are usually known already. Don't ask again.

## 2. Find out what was unclear

The learner's answer is what makes the rewrite useful, so get it specifically. If they haven't said, ask with AskUserQuestion:

- Question: `What should change in <step or entry>?`
- Header: `Clarify`
- Options:
  - `Explain why`: "The steps work, but I don't see why they're done this way."
  - `Smaller steps`: "Too much at once; break it up with more checks."
  - `Concept is new`: "It relies on something I don't know yet."
  - `It's wrong`: "The instructions don't match what I see, or don't work."
- `multiSelect: false`.

Follow up with one short question if you need a detail, such as which sentence lost them, or what they saw instead.

## 3. Send it to the tutor

Launch the tutor agent (Agent tool, `subagent_type: "tutor:tutor"`) with:

```
CLARIFY MODE. Target: <tutorial path> step <N> | <wiki entry path, or "new entry on <topic>">.
Reason: <explain why | smaller steps | concept is new | it's wrong>.
Learner's words: <what they said was unclear, or what they saw>.
Learner's progress: <step they're on, and whether they've already done the target step>.
Evidence: <for "it's wrong": the correct path, API or version you confirmed, and where from>.
```

Subagents may run in the background. If so, wait for its completion notification; don't poll it and don't guess its result.

## 4. Report

Give the learner what the tutor reports:

- The files changed, with a line on each change. Remind them that `git diff` shows the exact edits.
- Whether the change affects work they've already done (for example, a rewritten step they've completed now uses a different name), and what to adjust.
- Any tier change the tutor suggests. Move the topic in the learner profile, found with [learner-profile.md](../../references/learner-profile.md), only if the learner agrees.
- If the tutor says the profile is still in the tutorials folder, offer to move it, as learner-profile.md describes.
- For `Concept is new`, write a `stated` learning record of what the learner said they didn't know, following [learning-records.md](../../references/learning-records.md). Skip it if the topic is already rated New, or an active record already says so. The other reasons are about the tutorial, not the learner, so they get no record.
