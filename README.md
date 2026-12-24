# claude-plugins

A Claude Code plugin marketplace.

## Plugins

| Plugin | What it does |
|---|---|
| [tutor](plugins/tutor/README.md) | Writes hands-on tutorials for changes you want to make yourself, pitched to what you already know, plus a reference wiki of the theory behind them. |
| [blender](plugins/blender/README.md) | A Blender technical artist agent that works through the Blender MCP server and exports game-ready FBX/glTF for Unity and Godot. |
| [material-maker](plugins/material-maker/README.md) | Creates, checks, previews and exports procedural PBR materials with Material Maker, without opening its user interface. |

## Install

Add the marketplace once:

```
/plugin marketplace add Togusa09/claude-plugins
```

Then install the plugins you want:

```
/plugin install tutor@anarksoft-plugins
```

To offer a plugin to everyone working on a project, add this to the project's `.claude/settings.json`:

```json
{
  "extraKnownMarketplaces": {
    "anarksoft-plugins": {
      "source": { "source": "github", "repo": "Togusa09/claude-plugins" }
    }
  },
  "enabledPlugins": { "tutor@anarksoft-plugins": true }
}
```

## Repo layout

```
.claude-plugin/marketplace.json   ← lists every plugin in the repo
plugins/<name>/
  .claude-plugin/plugin.json      ← the plugin's manifest
  agents/                         ← subagents (*.md)
  skills/<skill>/SKILL.md         ← skills
  README.md
```

## Adding a plugin

1. Create `plugins/<name>/.claude-plugin/plugin.json` with at least `name`, `version` and `description`.
2. Add its agents, skills, commands, hooks or MCP servers under `plugins/<name>/`.
3. Add an entry to `plugins` in `.claude-plugin/marketplace.json` with `"source": "./plugins/<name>"`.
4. Add a row to the table above.

Bump a plugin's `version` in its `plugin.json` when you change it, so people who installed it get the update.

## Develop locally

Load one plugin without installing it:

```
claude --plugin-dir ./plugins/<name>
```

or add this folder as a local marketplace:

```
/plugin marketplace add C:/Source/claude-plugins
/plugin install <name>@anarksoft-plugins
```
