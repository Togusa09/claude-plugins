# material-maker

Procedural PBR materials for Claude Code, made with [Material Maker](https://www.materialmaker.org). Claude writes the material graph (a `.ptex` file), checks it, looks at a rendered preview and exports the textures, without opening Material Maker's user interface.

## What's included

| Component | Name | What it does |
|---|---|---|
| Skill | `/material-maker:material-maker` | Finds nodes and their parameters, writes and checks `.ptex` files, renders previews, exports textures for a target engine, and searches the materials shared on materialmaker.org. Claude loads it automatically when you ask for a procedural material or tileable texture. |

## Requirements

- Material Maker: the official 1.8 release, or a build that has the extended command line. The plugin doesn't install it.
- Python 3.8 or later. No packages are needed.
- A GPU and a display, for checks, previews and exports.

Tested on Windows only. Linux is untested, and the official macOS builds aren't supported.

## Install

```
/plugin marketplace add Togusa09/claude-plugins
/plugin install material-maker@anarksoft-plugins
```

The first time you use it, Claude asks where Material Maker is if it can't find it, and remembers the answer. To set it yourself, run this from the skill's folder:

```
python scripts/mm.py setup <Material Maker executable, install directory or source directory>
```

## Use

```
Make me a mossy stone wall material and export it for Godot at 2048 to assets/materials/mossy_stone.
```

You get the textures and the `.ptex` file, so you can keep editing the material in Material Maker.

## What it writes and connects to

- The Material Maker location is saved in `~/.material_maker_skill.json`.
- A cache is kept in `%LOCALAPPDATA%\material-maker-skill` (`~/.cache/material-maker-skill` on Linux). Your Material Maker installation isn't modified.
- Searching for and downloading shared materials uses the public materialmaker.org API. Shared materials have their own licenses, and Claude gives you the credit line for any it uses.

## Maintenance

`skills/material-maker/scripts/godot/cli.gd` is a copy of `material_maker/tools/cli/cli.gd` from the `cli-automation` branch of Material Maker. Copy later changes across and bump the plugin version. Material Maker's MIT license is in [LICENSE.md](skills/material-maker/scripts/godot/LICENSE.md) beside it.
