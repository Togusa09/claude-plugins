# Texture packing

Engines store several grayscale maps in the channels of one texture, and each expects its own layout. The export
target selects the layout, so use the target of the engine and do not repack textures by hand. Follow the
convention of the project if it has one.

| Engine | Target | Packed file | R | G | B | A | Normal map |
|---|---|---|---|---|---|---|---|
| Godot 4 | Godot/Godot 4 Standard, Godot/Godot 4 ORM | _orm.png | occlusion | roughness | metallic | | OpenGL (Y+) |
| Unity HDRP, or URP with one packed map | Unity/HDRP | _maskmap.png | metallic | occlusion | detail mask (always 1) | smoothness | OpenGL (Y+) |
| Unity URP, separate occlusion | Unity/URP | _metal_smoothness.png, and _occlusion.png | metallic | metallic | metallic | smoothness | OpenGL (Y+) |
| Unreal 4 and 5 | Unreal/Unreal Engine 4, Unreal/Unreal Engine 5 | _orm.png | occlusion | roughness | metallic | | DirectX (Y-) |

Smoothness is 1 - roughness. *Unity/3D* (built-in pipeline) has the same layout as *Unity/URP*, and *Blender*
writes separate files.

## All engines

* Only albedo and emission are colors (sRGB). All other textures are data and must be imported as **linear**, or
  roughness and metallic values are wrong.
* A normal map made for the other convention looks inverted: bumps look like holes. Export with the right target.
* A file is only written when one of its inputs is connected to the material node.
* The *roughness* parameter of the material node is **not** in the textures, and neither is *metallic* when its input
  is connected. Only some targets write them in the engine's material file (*Godot 4 Standard* and *Unity/HDRP* do,
  *Godot 4 ORM*, *Unity/URP* and Unreal do not, or not correctly). To get the same result everywhere, set
  both parameters to 1 and connect the final values, for example with `uniform_greyscale` nodes.

## Unity

* **Turn off "sRGB (Color Texture)"** for the mask map, metal_smoothness, occlusion and height textures: the
  exported .meta files turn it on, which is wrong.
* **Exporting again with Unity/HDRP replaces the .meta files**: the setting above is lost, and each texture gets a
  new GUID, so materials in the project lose their textures. Export to a directory outside the project and
  copy only the .png files over the old ones. *Unity/URP* keeps existing .meta files.
* **Mask map in URP**: use the textures of *Unity/HDRP* but not its .mat file, which is for HDRP. In a URP Lit
  material, assign the mask map to both Metallic Map and Occlusion Map, with Smoothness 1 and Source
  Metallic Alpha.

## Unreal

Import _orm.png with sRGB off and the Masks compression setting. The import script of the Unreal Engine 5 target
does not set them, so check the texture after importing it.
