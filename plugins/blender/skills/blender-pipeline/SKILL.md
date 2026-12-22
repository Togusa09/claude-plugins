---
name: blender-pipeline
description: Rules for getting assets out of Blender and into a game engine - units and axes, mesh hygiene, naming, rigging for humanoid retargeting, animation baking, and FBX/glTF export and verification settings for Unity and Godot. Use when preparing, checking or exporting Blender assets for a game engine.
---

# Blender to game engine pipeline

The project's own CLAUDE.md or asset docs override anything here. When a repo already has an import pipeline (for example Unity AssetPostprocessors or import presets), read it first and match it.

## Scene setup

- Metric units, Unit Scale 1.0, so 1 Blender unit = 1 m. Check `scene.unit_settings.scale_length == 1.0`.
- Characters stand on the origin, face -Y (Blender's "front"), with feet at Z=0.
- Set the object origin on purpose: at the feet for characters and props, at the hinge for doors, at the snap point for modular kit pieces.

## Mesh hygiene (check before every export)

- Apply rotation and scale on meshes and armatures: `bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)`. With an armature, apply on the rig and its children together, then confirm the pose is unchanged.
- Recalculate normals outward. Check for non-manifold edges, loose vertices, zero-area faces and duplicate vertices with `bmesh`, and report the counts instead of fixing them silently when that would change the art.
- No n-gons on deforming areas. Triangulating is optional (both engines triangulate on import), but control it when the shading depends on it.
- UV0 for textures. Add a non-overlapping UV1 for lightmaps only when the project bakes lighting.
- Apply or remove modifiers on purpose. Keep the armature modifier last. Exporters apply other modifiers only if "Apply Modifiers" is on.
- Name meshes, materials and bones clearly: no `.001` suffixes and no `Cube`/`Material` defaults.

## Rigging for humanoid retargeting (Unity Humanoid / Godot SkeletonProfile)

- Bind and rest pose in a T-pose or A-pose with straight limbs. Unity's Humanoid avatar wants the rest pose close to a T-pose.
- One root bone (`Root` at the origin, or `Hips` as the topmost deform bone), with a standard chain: Hips > Spine > Chest > (UpperChest) > Neck > Head; Shoulder > UpperArm > LowerArm > Hand; UpperLeg > LowerLeg > Foot > Toes.
- Deform bones and control bones are separate. Export only deform bones. Constraints and IK do not export; bake them.
- Every vertex is weighted, at most 4 influences per vertex (the engine default), and weights are normalized.

## Animation

- One action per clip, named for the clip (`Idle`, `Walk`, `Run_Fwd`). Push each to an NLA track, or make sure the exporter bakes all actions.
- Bake constraints and IK into keys before export (Bake Action: visual keying, clear constraints on a copy).
- Unity root motion: move the root/hips bone in the clip and let Unity's clip settings decide root motion. Do not animate the armature object itself.

## Unity (FBX)

Unity is Y-up, left-handed, 1 unit = 1 m. Blender is Z-up, right-handed.

FBX export (`bpy.ops.export_scene.fbx`):
- `use_selection=True` (or a collection), `object_types={'ARMATURE','MESH'}` (add `'EMPTY'` when sockets are needed)
- `apply_scale_options='FBX_SCALE_ALL'`, `global_scale=1.0`
- `axis_forward='-Z'`, `axis_up='Y'`, `bake_space_transform=True`. Without the bake, root objects come in with a -90 X rotation. With it, check that the armature still imports correctly; if not, turn it off and use Unity's **Bake Axis Conversion** import option instead.
- `mesh_smooth_type='FACE'`, `use_tspace=True` when normal maps are used
- `add_leaf_bones=False`, `use_armature_deform_only=True`, `primary_bone_axis='Y'`, `secondary_bone_axis='X'`
- `bake_anim=True`, `bake_anim_use_all_actions=True`, `bake_anim_use_nla_strips=False` (or the reverse when using NLA), `bake_anim_simplify_factor` 0.0 to 0.5 for precise motion
- `path_mode='COPY'`, `embed_textures=False`. Unity assigns materials better from separate texture files.

Unity naming conventions:
- `_LOD0`, `_LOD1`... suffixes on sibling meshes make Unity build a LODGroup automatically.
- Sockets and attachment points: empties with clear names (`Socket_Hand_R`).

## Godot (glTF)

- Export `.glb` with `bpy.ops.export_scene.gltf(export_format='GLB', export_yup=True, export_apply=True)`. Godot is Y-up, 1 unit = 1 m, and glTF converts the axes for you.
- Godot import hints: name suffixes `-col`, `-colonly`, `-convcolonly`, `-noimp` and `-loop` (on animations) control import behaviour.
- Use Principled BSDF only. glTF exports base color, metallic/roughness, normal, emission and alpha, not arbitrary node graphs. Bake anything else.

## Textures and PBR

- Export at power-of-two sizes. Color maps are sRGB; normal, roughness, metallic and AO maps are Non-Color.
- Unity URP/Lit wants metallic in R and smoothness in A (smoothness = 1 - roughness). glTF wants occlusion/roughness/metallic packed as R/G/B. Pack only when the project asks.
- Normal maps: Blender and glTF are OpenGL (+Y). Unity and Godot also expect OpenGL, so do not flip green.

## Verify an export

Re-import into a factory-startup background session and check:
1. object and mesh count and names,
2. dimensions in metres (the character's height should be roughly right),
3. orientation (character faces the engine's forward axis, upright),
4. bone count, root bone name, no leaf bones,
5. action/clip names and frame ranges,
6. material count and texture paths resolve.

Report each check as passed or failed. A quick viewport render of the re-imported file is the final visual check.
