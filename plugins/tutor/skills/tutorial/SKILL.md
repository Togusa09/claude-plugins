---
name: tutorial
description: Write a hands-on tutorial with the tutor agent, pitched to what the learner already knows. It runs the tutor's scope phase, asks the learner how familiar they are with the topics it found, saves the answers to the learner profile, then has the same tutor write the tutorial. Use this whenever the user asks for a tutorial, e.g. "/tutorial 05", "write the tutorial for plan step 7", "teach me how to add caching", instead of launching the tutor agent in one go.
argument-hint: <plan step | topic>
---

# Tutorial with a knowledge check

The tutor agent runs as a subagent, so it can't ask the learner questions. This skill splits its work in two around a question you ask on its behalf:

1. **Scope**: the tutor researches and lists the knowledge areas the tutorial depends on. It writes nothing.
2. **Ask**: you ask the learner about the areas the learner profile (`LEARNER.md`) doesn't cover yet, and record the answers there.
3. **Write**: the same tutor, with its research still in context, writes the tutorial pitched to those answers.

The argument is a free-form topic, or a reference to a step in the project's plan or roadmap (for example `05` when the project has numbered plan files). If there is no argument, ask what the tutorial should cover.

If the project's `CLAUDE.md` names other folders for tutorials, use that folder wherever this file says `docs/tutorials/`.

## The tutor agent's name

This skill ships in the `tutor` plugin, so the agent is registered as `tutor:tutor`. Use that as the `subagent_type`. If that name isn't in the Agent tool's list of agent types, use the listed type whose name ends in `tutor`. If none is listed, tell the user the tutor agent isn't installed and stop.

## 0. Learner profile

Before step 1, find the learner profile with [learner-profile.md](../../references/learner-profile.md). It lives in its own learner folder, `.tutor/` by default, which git ignores. If an old profile is still in the tutorials folder, offer to move it, as that file describes. If there's no profile at all, create it there now, with the folder's `.gitignore`.

## 1. Scope

Launch the tutor agent (Agent tool, `subagent_type: "tutor:tutor"`) with this prompt, filling in the target:

```
SCOPE MODE. Target: <plan step and its file, if any | topic>.
Follow your "Scope mode" instructions: research the target, read
the learner profile at <its path>, and return the knowledge areas the tutorial
depends on that the profile does not already rate. Write no files.
```

Subagents may run in the background. If so, wait for its completion notification; don't poll it and don't guess its result. Keep its agent ID or name for step 4.

The tutor returns a short list, most important first, of `topic | why it matters for this step | suggested tier`, plus any profile topics it will rely on. If it returns no unrated topics, skip to step 4 with "no new answers".

## 2. Ask

Ask with AskUserQuestion: one question per topic, at most 4 questions per call.

- Question: `How familiar are you with <topic>? (Used for: <why, a few words>)`
- Header: the topic, 12 characters at most.
- Options, in this order:
  - `Know it well`: "Skip explanations; just note project-specific conventions."
  - `Some familiarity`: "Only how this project uses it, and its gotchas."
  - `New to me`: "Full background, reasoning and a wiki page."
- `multiSelect: false`. Put the tutor's suggested tier first and add " (Suggested)" to its label.

If there are more than 4 topics, ask about the first 4, then the next 4 in a second call. Stop after 8. Treat any topics left over as `Some familiarity`, and tell the learner which ones you assumed.

If the learner answers with "Other", read their note, map it to a tier, and keep the note.

## 3. Record

Add each answered topic to `LEARNER.md` as a bullet under its tier (`Know it well` → Known, `Some familiarity` → Familiar, `New to me` → New). Keep any note as `- <topic> — <note>`. If the topic is already in another tier, move it. Don't add assumed topics; they stay unrated so they come up again.

If an "Other" note says more about what the learner knows than the tier can, such as "I know SQL well but have never written a migration", also write a `stated` learning record for it, following [learning-records.md](../../references/learning-records.md). Plain tier answers get no record.

## 4. Write

Continue the **same** tutor with SendMessage (load it with ToolSearch `select:SendMessage` if it isn't loaded yet):

```
WRITE MODE. The learner's answers are recorded in <profile path>:
<topic: tier, one per line, plus any assumed topics>.
Now do your normal workflow for the target and pitch each topic to its tier.
```

If SendMessage isn't available or the agent can't be reached, launch a new tutor agent with the same text, plus the target and the scope list from step 1.

When it finishes, give the learner what it reports: the tutorial path, the summary and time estimate, the wiki entries added or updated, and any topics it assumed. Mention that they can move topics between tiers in `LEARNER.md` (give its path) at any time. If you created the profile in this run, also say that git ignores its folder, so the profile stays out of the repository.
