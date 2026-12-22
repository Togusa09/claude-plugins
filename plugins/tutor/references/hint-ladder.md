# The hint ladder

Used by the `stuck` and `check` skills for problems that are part of what the step teaches. Problems outside the lesson (UI, setup, mistakes in the tutorial) get a direct answer instead.

## The rungs

1. **Nudge**: point their attention without saying what's wrong. "Compare what the Check prints with what you get: which value is off?"
2. **Location**: say where the problem is. "It's in `update()`, in the loop condition."
3. **Concept**: name the idea they're missing, explain it briefly, and link the wiki entry if there is one.
4. **Shape**: the structure of the fix, in pseudo-code or words, not their code corrected.
5. **Solution**: point them to that step's block in the tutorial's Reference solution, and explain the difference from what they wrote.

## Rules

- **One rung per reply.** Then stop and ask whether they want another. Don't climb on your own.
- **Tutorial hints first.** If the step has `Hint` blocks, ask which they've opened, and point to the next one before writing your own. Your rungs continue from where those leave off.
- **Starting rung.** Find the topic the problem falls under in `LEARNER.md`: **Known** starts at rung 1, **Familiar** at rung 2, **New** at rung 3. Unrated topics count as Familiar. Then check the learner's records for the topic (see [learning-records.md](learning-records.md)). If an active `misconception` or `gap` record matches the problem, start at rung 3: name the idea and remind them they've met it before. The profile's Preferences section overrides all this, and so does the learner asking for more or less help.
- **No corrected code in rungs 1–3.**
- **Earliest mistake first.** If there are several, deal with the earliest; later ones are often caused by it.
