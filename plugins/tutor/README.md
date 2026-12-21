# tutor

Learning by doing in Claude Code. Instead of making a change for you, Claude researches it and writes a step-by-step tutorial that you work through yourself. It also builds a reference wiki of the theory and links behind each tutorial.

## What's included

| Component | Name | What it does |
|---|---|---|
| Skill | `/tutor:tutorial <topic>` | Asks the tutor to scope the topic, asks you how familiar you are with each area it needs, records the answers, then has the tutor write the tutorial at the right level. |
| Agent | `tutor:tutor` | Researches the codebase and writes tutorials and wiki entries. It only writes inside the tutorial and reference folders and never edits your code. |

## Install

```
/plugin marketplace add <github-user>/claude-plugins
/plugin install tutor@anarksoft-plugins
```

## Use

```
/tutor:tutorial add rate limiting to the API client
```

You'll be asked how familiar you are with up to 8 topics the tutorial depends on. Your answers go into `docs/tutorials/LEARNER.md`, so you're only asked about each topic once. Edit that file at any time to move a topic between **Known**, **Familiar** and **New**.

You can also talk to the agent directly, for example "ask the tutor to review my attempt at the last tutorial" or "ask the tutor to explain how the event loop works and add a reference page".

## Files it writes in your project

| Path | Contents |
|---|---|
| `docs/tutorials/YYYY-MM-DD-topic.md` | The tutorials |
| `docs/tutorials/LEARNER.md` | Your learner profile |
| `docs/reference/` | The reference wiki, one topic per file, with an index at `README.md` |

To use other folders, say so in your project's `CLAUDE.md`, for example:

```markdown
Tutorials live in `learning/tutorials/` and the reference wiki in `learning/reference/`.
```

The agent follows your project's `CLAUDE.md` and the skills in `.claude/skills/` when deciding what conventions to teach, so tutorials match your codebase's language and style.
