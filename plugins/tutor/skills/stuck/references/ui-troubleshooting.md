# UI and tool problems

The learner can't find, or can't use, a menu, option, panel, button or command that the tutorial names. Finding a menu is almost never the lesson, so the aim is a direct, correct answer, quickly.

## 1. See what they see

Ask for a screenshot, or for the exact path they followed and where it stopped matching ("Project > Project Settings opens, but there's no Physics section"). Don't guess from a vague description.

## 2. Find the versions

Version drift is the usual cause. Find three things:

- **What the tutorial was written for**: the tutorial's **Tools** line, or a version noted in the step.
- **What the project expects**: pinned versions in the project, such as `project.godot` (`config/features`), `package.json` (`engines`, `devDependencies`), `.tool-versions`, `global.json`, `rust-toolchain.toml`, `pyproject.toml`, `.nvmrc`, or a Dockerfile.
- **What the learner is running**: ask, or check with the tool's `--version` flag, or have them look in Help > About.

If the learner's version differs from the project's, tell them. They may need the project's version, not just a different menu path.

## 3. Look it up

Find the path in the **official docs for the learner's version** (WebFetch, or WebSearch to find the page). For renamed or moved options, check that version's changelog or migration guide. Don't give a menu path from memory as if it's certain. If you can't confirm it, say so, and tell them how to find it themselves (for example a settings search box or command palette).

## 4. Other common causes

If the version matches, check these before deciding the tutorial is wrong:

- **Context**: the option only appears when something is selected or open (a node, file, scene or project), or in a particular mode or workspace.
- **Hidden settings**: behind an "Advanced settings" toggle, a "show all" filter, or a collapsed section.
- **Feature not enabled**: a plugin, extension, add-on or project setting that has to be turned on first.
- **Platform**: different menu names or shortcuts on macOS, Windows and Linux (Preferences vs Settings, Cmd vs Ctrl).
- **Layout**: a narrow window hiding toolbar items, a closed or docked panel (usually reopened from a View or Window menu), or a customised layout.
- **Language**: the editor's UI language differs from the tutorial's.

## 5. Answer

Give the correct path for their version, step by step. If the option doesn't exist in their version, give the nearest equivalent (another menu, a config file, a command) and say what differs.

## 6. Fix the source

- If the tutorial's path is wrong for the project's version, offer `/tutor:clarify` to correct the step.
- If the tutorial is right and the learner's tool is just a different version, offer to add a note to the step's Troubleshooting section instead.
