# Learning records

Used by the tutor skills to record what the learner has shown they know or don't know, and by the tutor agent and the hint ladder to read it. `LEARNER.md` says which tier each topic is in. Learning records hold the evidence behind those tiers, and the misconceptions worth coming back to.

## Where they live

In `learning-records/` inside the learner folder (see [learner-profile.md](learner-profile.md)), so they're as private as the profile. Create the folder the first time you write a record. If the learner folder doesn't exist yet, create it first, with its `.gitignore`, as learner-profile.md describes.

Files are numbered: `0001-short-slug.md`, `0002-…`. To name a new one, take the highest existing number and add one.

If the profile's Preferences section has `- Learning records: off`, write no records. Existing records can still be read.

## When to write one

Only for evidence, and only for something non-trivial:

| Kind | When | Example |
|---|---|---|
| `demonstrated` | The learner did or explained something that shows usable understanding: wrote a step's "You'll learn" part themselves without the reference solution, or answered an understanding question clearly. | Wrote the spatial hash lookup unaided, and explained why the cell size matters. |
| `stated` | The learner described their prior knowledge in more detail than a tier holds. | "I know SQL well, but I've never written a migration." |
| `misconception` | The learner believed something wrong about the topic and it was corrected. These are the most valuable records. | Thought `_process` ran at a fixed rate; corrected to `_physics_process`. |
| `gap` | A lesson problem showed something the learner didn't know: a blocking mistake at layers 1–3 of `check`, or a `stuck` problem that needed the Concept hint or later. | Didn't know signals need connecting before they fire. |

Don't write a record for:

- **Coverage.** A topic appearing in a tutorial isn't learning. Wait for evidence.
- **Incidental problems**: UI, setup, typos, or mistakes in the tutorial itself.
- **Activity.** Records aren't a session log. Nothing gets recorded just because a step was finished.
- **A plain tier answer.** That's already in `LEARNER.md`.
- **Something already recorded.** If an active record on the same topic says the same thing, leave it.

## Format

```markdown
# <What was learned or established, as a short sentence>

- Topic: <the topic, named as in LEARNER.md>
- Kind: demonstrated | stated | misconception | gap
- Date: YYYY-MM-DD
- Source: <tutorial path> step <N> | /tutor:tutorial | /tutor:clarify
- Status: active

1–3 sentences: what the learner knows, believed or lacked, and what that changes about future tutorials.

**Evidence:** optional. What they wrote or said that shows it.
```

Keep it short. A record that runs past a few lines is turning into notes.

## Superseding

When new evidence contradicts an active record on the same topic, write the new record and change the old one's status to `Status: superseded by <new number>`. Don't delete the old one. For example, a `gap` or `misconception` is superseded by a later `demonstrated` record that shows the learner now has it.

## After writing

Tell the learner in one line what you recorded, for example: `Noted in your learning records: you've got the difference between _process and _physics_process.` They can edit or delete any record, or turn records off with `- Learning records: off` under Preferences.

When a record backs a tier change you're suggesting, cite it ("see record 0007"). If the learner agrees to the change, add the number after the topic in `LEARNER.md`, for example `- Signals — see 0007`.

## Reading them

Find the records for a topic by searching the folder for its `Topic:` line, and skip superseded ones. How readers use them:

- **Suggesting a tier** (tutor's scope mode): `demonstrated` and `stated` records point up, `gap` and `misconception` records point down.
- **Writing a tutorial**: for each active `misconception` or `gap` on a topic the tutorial uses, deal with it in the step that relies on it. Say the correct idea outright, give the step a Check that would catch the mistake, or add a Troubleshooting entry for its symptom.
- **Hints**: see "Starting rung" in [hint-ladder.md](hint-ladder.md).
- **Understanding questions** (`check`): an active `misconception` on a topic the step uses makes a good question, to see whether the correction stuck.
