# tutor

Learning by doing in Claude Code. Instead of making a change for you, Claude researches it and writes a step-by-step tutorial that you work through yourself. It also builds a reference wiki of the theory and links behind each tutorial.

## What's included

| Component | Name | What it does |
|---|---|---|
| Skill | `/tutor:tutorial <topic>` | Asks the tutor to scope the topic, asks you how familiar you are with each area it needs, records the answers, then has the tutor write the tutorial at the right level. |
| Skill | `/tutor:stuck [what's wrong]` | Helps when you're stuck partway through a tutorial. Works out which step you're on, answers problems outside the lesson directly (UI that doesn't match, setup, mistakes in the tutorial) and gives graduated hints for the lesson itself. Never edits your code. |
| Skill | `/tutor:check [step N \| all]` | Checks your work when you think you've finished a step or the tutorial: runs the checks and tests, compares with the reference solution, flags anything that will break later steps, and moves your progress on. Can also ask a question or two to check you understood, if you want that. |
| Skill | `/tutor:clarify <step or topic>` | Asks what was unclear about a tutorial step or wiki entry, then has the tutor rewrite just that part. Use `git diff` to see what changed. |
| Agent | `tutor:tutor` | Researches the codebase and writes tutorials and wiki entries. It only writes inside the tutorial and reference folders and your learner profile, and never edits your code. |

## Install

```
/plugin marketplace add Togusa09/claude-plugins
/plugin install tutor@anarksoft-plugins
```

## Use

```
/tutor:tutorial add rate limiting to the API client
```

You'll be asked how familiar you are with up to 8 topics the tutorial depends on. Your answers go into your learner profile, `.tutor/LEARNER.md`, so you're only asked about each topic once. Edit that file at any time to move a topic between **Known**, **Familiar** and **New**.

Each step has collapsed hints and its own collapsed reference solution, so you can get help without seeing the whole answer.

When you get stuck:

```
/tutor:stuck the Check in step 3 prints 0 instead of 9.8
/tutor:stuck I can't find the Physics section in Project Settings
```

You get a direct answer if the problem is outside what the step teaches. If it's the lesson itself, you get one hint at a time and choose when to ask for the next, ending with the step's reference solution. Hints start vaguer for topics you rated Known and more concrete for topics you rated New.

When you've finished a step, or the whole tutorial:

```
/tutor:check
/tutor:check all
```

With no argument it checks every step you've worked on since your progress was last moved on. To skip an earlier step, mark it done in `docs/tutorials/README.md`, or ask Claude to. The first time, you're asked whether you also want questions to check your understanding. The answer is saved under Preferences in `.tutor/LEARNER.md` as `Understanding questions: on` or `off`; change it there at any time.

When a step needs more explanation, or turns out to be wrong:

```
/tutor:clarify step 4 — why a quaternion and not Euler angles?
```

The step is rewritten in place; `git diff` shows the change.

You can also talk to the agent directly, for example "ask the tutor to review my attempt at the last tutorial" or "ask the tutor to explain how the event loop works and add a reference page".

## Files it writes in your project

| Path | Contents |
|---|---|
| `docs/tutorials/YYYY-MM-DD-topic.md` | The tutorials |
| `docs/tutorials/README.md` | Index of tutorials, with each one's status (`Not started`, `Step N of M`, `Paused (step N of M)`, `Done`) |
| `docs/reference/` | The reference wiki, one topic per file, with an index at `README.md` |
| `.tutor/LEARNER.md` | Your learner profile |
| `.tutor/learning-records/` | Evidence of what you've shown you know or don't, one note per file |
| `.tutor/.gitignore` | Contains `*`, so git ignores the `.tutor/` folder |

To use other folders, say so in your project's `CLAUDE.md`, for example:

```markdown
Tutorials live in `learning/tutorials/` and the reference wiki in `learning/reference/`.
```

The agent follows your project's `CLAUDE.md` and the skills in `.claude/skills/` when deciding what conventions to teach, so tutorials match your codebase's language and style.

### Your learner profile stays private

The tutorials and the wiki are the same for everyone, so they're committed: progress tracking and `/tutor:clarify` rely on their git history. Your learner profile is about you (what you know, and the preferences you've set), so it goes in its own folder, `.tutor/`, along with a `.gitignore` that contains just `*`. That one line makes git ignore the folder and everything in it, without changing your project's own `.gitignore`. Everyone who works through tutorials in the repository gets their own profile.

The profile lives in one checkout, so a fresh clone starts with an empty one. To keep it somewhere else, name the folder in `CLAUDE.md`:

```markdown
The learner profile lives in `~/.claude/tutor/`.
```

A folder outside the project lets one profile follow you across projects. Claude needs permission to write outside the project folder, so add the folder to `additionalDirectories` in your settings (or with `/permissions`). If you do want the profile committed, name a folder inside the repository and say in `CLAUDE.md` that the profile should be committed. The tutor then leaves out the `.gitignore`.

Earlier versions kept the profile at `docs/tutorials/LEARNER.md`. If yours is still there, the next tutor skill you run offers to move it. Git history still holds the old copy; removing it from there means rewriting history, which is up to you.

### Learning records

Your profile says how well you know each topic. Learning records keep the evidence behind it. When `/tutor:check` or `/tutor:stuck` sees you show a concept, miss one, or have a misunderstanding corrected, it writes a short note to `.tutor/learning-records/` (`0001-…md`, `0002-…md`) and tells you in one line. A topic coming up in a tutorial doesn't count as learning, so most sessions write nothing.

They're put to use in a few places:

- **New tutorials** handle your open misunderstandings in the steps that rely on them, with a clear explanation, a Check that catches the mistake, or a Troubleshooting entry. The tutorial never mentions you or your mistakes, because it's committed.
- **Hints** start at the concept when a problem matches something you've struggled with before.
- **Understanding questions**, if you've turned them on, can come back to an earlier misunderstanding to see whether the correction stuck.
- **Tier suggestions** cite the record they're based on.

A record that later evidence contradicts is marked `superseded`, not deleted, so you can see a topic improve. The records sit in the same ignored folder as your profile. Edit or delete them at any time, or turn them off by adding `- Learning records: off` under Preferences in `LEARNER.md`.

## Keeping Claude from doing the tutorial for you

Outside `/tutor:stuck`, Claude may simply fix your code if you mention a problem. To stop that across sessions, add a line like this to your project's `CLAUDE.md`:

```markdown
If a tutorial in `docs/tutorials/README.md` is in progress, don't edit the files it covers unless I ask you to. Help with `/tutor:stuck` instead.
```

## Stopping or pausing

The tutor only holds back while a tutorial is in progress (`Step N of M` in `docs/tutorials/README.md`). For problems in code no in-progress tutorial covers, Claude helps normally. To turn tutor help off, from lightest to heaviest:

1. **Pause the tutorial.** Tell Claude "pause the tutorial" (or "I'm stopping the tutorial"), or set its status to `Paused (step N of M)` yourself. This also lifts the `CLAUDE.md` line above, since it only covers tutorials in progress. Resume by running `/tutor:stuck` or `/tutor:check` on it, or by asking Claude to resume it.
2. **Disable the plugin**: `/plugin disable tutor@anarksoft-plugins`.
3. **Remove the `CLAUDE.md` line**, if you added it. It's yours, not the plugin's, so it stays in force even if the plugin is uninstalled.
