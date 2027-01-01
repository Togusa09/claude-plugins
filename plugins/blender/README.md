# blender

A senior Blender technical artist for Claude Code. It works in a live Blender session through the Blender MCP server, and gets assets out of Blender and into a game engine.

## What's included

| Component | Name | What it does |
|---|---|---|
| Agent | `blender:blender-artist` | Inspects and edits .blend files: modeling, UVs, materials, rigging, weight painting, animation cleanup, and exporting game-ready FBX/glTF. Inspects before changing anything, saves or pushes an undo step before destructive work, checks each step with screenshots and numbers, and re-imports every export to verify it. |
| Skill | `/blender:blender-pipeline` | The rules for Blender to game engine: units and axes, one file per object, mesh hygiene, naming, rigging for humanoid retargeting, animation baking, and FBX/glTF export and verification settings for Unity and Godot. The agent loads it automatically. |

## Requirements

- Blender running with the Blender MCP add-on enabled and its server started (Edit > Preferences > Add-ons > Blender MCP > Start).
- An MCP server named `blender` configured in Claude Code, so its tools are available as `mcp__blender__*`. The plugin doesn't install it.

Without a connected Blender, the agent falls back to the headless `*_for_cli` tools or `blender -b` through Bash, or stops and says so.

## Install

```
/plugin marketplace add Togusa09/claude-plugins
/plugin install blender@anarksoft-plugins
```

## Use

Give the agent the target engine, the output path and what counts as done:

```
Ask the blender artist to export the Knight rig and its Idle/Walk actions as FBX for Unity to Assets/Characters/Knight.fbx. It should be 1.8 m tall, face forward and have no leaf bones.
```

It reports what it changed, the files it wrote, the paths of its verification images, and which checks passed or failed.

The project's own `CLAUDE.md` or asset docs override the pipeline skill. If the repo already has an import pipeline, such as Unity import presets, the agent reads it and matches it.

The agent keeps user-level memory for things that stay true across projects, such as the Blender executable path, version quirks and export settings that worked.

### One file per object

For new work with two or more distinct objects, the agent gives each object its own .blend, build script and FBX/glTF export. A small assembly .blend links them together for placement and renders. The agent then only has to open and read the object it is changing. Keep the files in the same relative folders, or the assembly loses its links.

It doesn't split an existing combined .blend unless you ask, but may suggest it:

```
Ask the blender artist to split Workshop.blend into one file per object, with a linked assembly.
```

The original file is left unchanged.
