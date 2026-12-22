# The learner profile

Used by every tutor skill to find, create or move the learner profile. The profile describes one person, so it's kept out of git by default. The tutorials and the wiki are the same for everyone and are committed.

## Where it lives

The profile is `LEARNER.md` in the **learner folder**:

- If the project's `CLAUDE.md` names a folder for the learner profile, use that folder. It may be outside the project, for example `~/.claude/tutor/` for one profile shared by several projects.
- Otherwise, `.tutor/` at the project root.

The learner folder is set separately from the tutorials folder. A `CLAUDE.md` line that moves the tutorials doesn't move the profile.

The learner folder also holds the learner's records, in `learning-records/` (see [learning-records.md](learning-records.md)).

## Reading it

If there's no profile yet, treat every topic as Familiar. Don't create one just to read it.

## Creating it

When you need to write to the profile and the learner folder doesn't exist, create the folder with two files:

- `.gitignore`, containing the single line `*`. Git then ignores the folder and everything in it, including this file, without any change to the project's own `.gitignore`. Leave it out only if `CLAUDE.md` says the profile should be committed.
- `LEARNER.md`, from the template below.

If the folder exists but has no `.gitignore`, don't add one: the learner may have removed it on purpose.

```markdown
# Learner profile

How much the learner already knows. The tutor reads this before writing a tutorial or wiki entry, and pitches each topic to its tier. Topics here are broad areas ("git", "SQL"), not single facts.

`/tutor:tutorial` adds topics here after asking the learner. Edit it by hand at any time: move a topic between tiers, or add notes after a dash. A number after a topic (`— see 0007`) points to the record in `learning-records/` that the tier is based on.

## Known
Don't explain these. Write no wiki entry. Mention a project-specific convention in one line where the step uses it, or link the official docs.

## Familiar
Skip the theory. Explain only how this project uses the topic and its gotchas. A wiki entry gets just "In this project" and "Gotchas".

## New
Give full Background, the reasoning, and a wiki entry with theory and external resources.

## Preferences
- (e.g. "Terse Background sections; I'll ask if I need more.")
```

## Moving an old profile

Earlier versions kept the profile in the tutorials folder (`docs/tutorials/LEARNER.md`, or the folder `CLAUDE.md` names for tutorials), where git tracks it. If that file exists and the learner folder has no `LEARNER.md`, ask once, before anything else, with AskUserQuestion:

- Question: `Your learner profile is in <old path>, where git tracks it. Move it to <learner folder>, which git ignores?`
- Header: `Profile`
- Options:
  - `Move it`: "Keep my profile private to this checkout."
  - `Keep it there`: "Leave it where it is and keep it in git."
- `multiSelect: false`.

**Move it**: create the learner folder as in "Creating it", but write the old file's content as `LEARNER.md` instead of the template. Then delete the old file. This is the only file a tutor skill deletes, and the learner's answer allows it, even under a skill's read-only Bash rule. If git tracked the old file (`git ls-files <old path>` prints it), tell the learner:

- the deletion shows up in `git status`, for them to commit;
- earlier commits still contain the profile, and removing it from them means rewriting history, which is their call.

**Keep it there**: use the old file. Suggest adding a line like this to `CLAUDE.md`, so they aren't asked again:

```markdown
The learner profile lives in `docs/tutorials/`.
```

Use their actual tutorials folder in the line. Once `CLAUDE.md` names that folder, the profile is already in the learner folder, so there's nothing to move.
