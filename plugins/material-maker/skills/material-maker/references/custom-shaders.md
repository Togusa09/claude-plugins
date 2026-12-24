# Custom shader nodes

A custom shader node is for the part of an effect that existing nodes cannot do, alone or combined: read
"Prefer existing nodes" in SKILL.md first. It is defined in the material itself, with type **shader** and a
**shader_model** object. For example:

```json
{
  "name": "rings",
  "type": "shader",
  "parameters": { "count": 8 },
  "shader_model": {
    "name": "Rings",
    "longdesc": "Rings whose phase is changed by an input. The sine wave node has no such input.",
    "inputs": [
      { "name": "offset", "label": "Offset", "type": "f", "default": "0.0" }
    ],
    "parameters": [
      { "name": "count", "label": "Count", "type": "float", "min": 1, "max": 32, "step": 1, "default": 8 }
    ],
    "outputs": [
      { "type": "f", "f": "$(name_uv)_v", "shortdesc": "Rings" }
    ],
    "global": [
      "float rings(vec2 uv, float count) {",
      "    return 0.5+0.5*cos(6.28318530718*count*length(uv-vec2(0.5)));",
      "}"
    ],
    "instance": "",
    "code": "float $(name_uv)_v = rings($uv, $count+$offset($uv));"
  }
}
```

* **global**, **instance** and **code** are strings, or arrays of lines.
* The expression of an output is in the field that has the name of its type (**f** here).
* Inputs are functions: use *$offset($uv)*, not *$offset*. Inputs used in the **instance** section need
  "function": true.
* **$uv** is the position (0 to 1, y points down), **$seed** is the seed of the node and **$time** is the time.
* Variables in **code** must have a name that starts with *$(name_uv)*, and functions in **instance** a name that
  starts with *$(name)*. Functions in **global** cannot use any *$* variable.
* The helpers *rand(vec2)*, *rand2(vec2)*, *rand3(vec2)*, *rgb2hsv(vec3)* and *hsv2rgb(vec3)* are always
  available. **includes** is a list of node types whose global functions can be used, for example
  [ "perlin" ].
* The code is GLSL 4.5: names such as *input*, *output* and *sample* are reserved, and there is no
  implicit conversion from float to int.
* To make the result tileable, use *fract* and *mod* so the edges match.

## What existing nodes replace

Use `describe` to read the ports and parameters of these nodes.

| GLSL code | Nodes |
|---|---|
| Hash, value noise, Perlin noise, FBM loops | `perlin`, `fbm4` (its *noise* parameter selects the type), `noise2` |
| Distance to the nearest random point or cell border | `voronoi2` |
| Facets with sharp creases (foil, crumpled paper, rock) | `shard_fbm` |
| Scratches, dirt, brushed metal | `scratches2`, `dirt`, `noise_anisotropic` |
| *fract(uv\*n)* to repeat a shape, with random offsets or rotations | `tiler`, `splatter`, `circle_splatter` |
| Bricks, tiles, weaves, waves | `bricks3`, `beehive2`, `custom_tiles`, `weave2`, `pattern`, `sine_wave` |
| Random value for each cell | the *fill* output of a pattern, then `fill_to_random_grey2` or `fill_to_random_color3` |
| Random slope or gradient for each cell | the *fill* output of a pattern, then `fill_to_gradient2` |
| Moving, rotating, scaling or mirroring *uv* | `transform2`, `mirror`, `kaleidoscope2` |
| Adding a noise to *uv* | `warp`, `directional_warp`, `multi_warp2` |
| Distance functions of circles, boxes, lines... | `shape`, or `sdcircle`, `sdbox`... with `sdboolean_v` or `sdsmoothboolean_v`, then `sdshow` |
| *smoothstep* or *step* used as a threshold | `tones_step`; `tones_range` for a band |
| Remapping a range, *pow*, curves | `tones_map`, `tonality`, `math` |
| *min*, *max*, *abs*, *fract*, *mod*, products and sums | `math`; `smooth_minmax` for smooth versions |
| *mix* of colors or layers with a mask | `blend2` |
| Colors computed from a value | `colorize` |
| Loops that average neighbours | `gaussian_blur`, `fast_blur`, `directional_blur2`, `slope_blur2` |
| Several samples per pixel, to smooth thin lines | `supersample` |
| Normals, occlusion or edges computed from a height | `normal_map2`, `occlusion2`, `edge_detect` |

Reasons to keep a shader: each cell needs a calculation that the pattern nodes do not have, several
outputs must share the same cells or random values, or the same result needs a long chain of `math` nodes.

## Reusing custom nodes

Put a custom node and the nodes around it in a group, or save it as a shared node: see "Groups" in
[file-format.md](file-format.md).

Nodes shared on the Material Maker website have type "website:<id>", and are downloaded when the
material is loaded.
