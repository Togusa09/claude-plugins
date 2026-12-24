# File format

.ptex files are JSON files that contain a graph:

```json
{
  "type": "graph",
  "name": "simple_bricks",
  "label": "Graph",
  "nodes": [
    {
      "name": "bricks",
      "type": "bricks3",
      "seed_int": 1234567890,
      "parameters": { "rows": 6, "columns": 3, "mortar": 0.1, "bevel": 0.1 }
    },
    {
      "name": "random",
      "type": "fill_to_random_grey2",
      "seed_int": 3000000000,
      "parameters": {}
    },
    {
      "name": "color",
      "type": "colorize",
      "parameters": {
        "gradient": {
          "type": "Gradient",
          "interpolation": 1,
          "points": [
            { "pos": 0, "r": 0.3, "g": 0.1, "b": 0.06, "a": 1 },
            { "pos": 1, "r": 0.6, "g": 0.3, "b": 0.2, "a": 1 }
          ]
        }
      }
    },
    {
      "name": "normal",
      "type": "normal_map2",
      "parameters": { "size": 10, "strength": 1 }
    },
    {
      "name": "Material",
      "type": "material",
      "parameters": { "size": 10, "metallic": 0, "roughness": 0.9 }
    }
  ],
  "connections": [
    { "from": "bricks", "from_port": 1, "to": "random", "to_port": 0 },
    { "from": "random", "from_port": 0, "to": "color", "to_port": 0 },
    { "from": "color", "from_port": 0, "to": "Material", "to_port": 0 },
    { "from": "bricks", "from_port": 0, "to": "normal", "to_port": 0 },
    { "from": "normal", "from_port": 0, "to": "Material", "to_port": 4 }
  ]
}
```

## Nodes

* **name** is unique in the graph, and is used by connections.
* The graph must have one material node, and its name must be **Material**. Its type is usually
  *material*.
* **node_position** (an object with *x* and *y*) is optional. `mm.py layout` adds it, and does
  not modify the result.
* **seed_int** (0 to 4294967295) is the seed of nodes that use randomness. Always define it, with a
  different value for each node: the default seed depends on the position, so two noise nodes
  without position nor seed generate the same image. Use values that are **millions apart** over the whole
  range: close values, such as 1, 2 and 3, generate the same image.
* Always define **size** parameters: the value that is used when they are omitted may be small.
* **generic_size** is the number of repetitions of variadic nodes, whose port names contain *#* in the
  node list. For example, a *blend2* node with "generic_size": 2 has inputs 0 (background),
  1 and 2 (layer 1 and its opacity), 3 and 4 (layer 2 and its opacity), and parameters
  *blend_type1*, *amount1*, *blend_type2* and *amount2*.

## Groups

A group is a node of type **graph** that contains its own nodes and connections. Use one for a part that is
used twice, or that has one clear purpose:

```json
{
  "name": "speckle",
  "type": "graph",
  "label": "Speckle",
  "shortdesc": "Speckle",
  "longdesc": "Height of small bumps, limited by a mask",
  "seed_int": 2100000000,
  "parameters": { "scale": 16 },
  "nodes": [
    {
      "name": "gen_inputs", "type": "ios", "parameters": {},
      "ports": [ { "name": "mask", "type": "f", "shortdesc": "Mask", "longdesc": "" } ]
    },
    {
      "name": "gen_outputs", "type": "ios", "parameters": {},
      "ports": [ { "name": "height", "type": "f", "shortdesc": "Height", "longdesc": "" } ]
    },
    {
      "name": "gen_parameters", "type": "remote",
      "parameters": { "scale": 16 },
      "widgets": [
        {
          "name": "scale", "label": "Scale", "type": "linked_control",
          "shortdesc": "Scale", "longdesc": "The number of bumps",
          "linked_widgets": [
            { "node": "noise", "widget": "scale_x" },
            { "node": "noise", "widget": "scale_y" }
          ]
        }
      ]
    },
    {
      "name": "noise", "type": "perlin", "seed_int": 700000000,
      "parameters": { "scale_x": 16, "scale_y": 16, "iterations": 4, "persistence": 0.5 }
    },
    { "name": "masked", "type": "math", "parameters": { "op": 2 } }
  ],
  "connections": [
    { "from": "noise", "from_port": 0, "to": "masked", "to_port": 0 },
    { "from": "gen_inputs", "from_port": 0, "to": "masked", "to_port": 1 },
    { "from": "masked", "from_port": 0, "to": "gen_outputs", "to_port": 0 }
  ]
}
```

* The names *gen_inputs*, *gen_outputs* and *gen_parameters* are required. Outside the group, port numbers are the
  positions in the *ports* arrays.
* Each widget is a parameter of the group. It sets the parameters listed in **linked_widgets**, which can also
  belong to a group inside this one. The **parameters** of the group contain its value.
* The seed of a group is **added** to the seeds of the nodes inside: give each copy its own *seed_int*, or the
  copies generate the same noise.
* `check` shows problems inside a group as *speckle/noise*, and `preview --node speckle/noise` shows a node in it.
* Output the height and the masks, not only the final color, so other layers can use them.
* Make variants with parameters: gold and silver foil are the same group with other values, not two graphs.

### Sharing a group between materials

| | Group in the .ptex file | Shared node (.mmg file) |
|---|---|---|
| Material opens on another computer | Yes | Only when the .mmg file is installed there |
| A change reaches other materials | No, each one has a copy | Yes, all that use it, after exporting them again |

Use a group for a part of one material. Use a shared node when several materials need the same part, and
**ask the user first**, because it writes outside their project and adds a file they must keep.

To make one, save the group object without its *name* as *<type>.mmg* in the *shared_nodes* directory of the
user data directory (*%APPDATA%\material_maker_2* on Windows). Create that directory if needed. Then use
it as any other node: { "name": "speckle", "type": "<type>", "seed_int": 2100000000, "parameters": { "scale": 16 } }.
Custom shader nodes can be shared in the same way.

* Choose a type with a prefix, such as *myproject_speckle*, that no node in `list` has.
* Keep a copy of the .mmg file beside the materials. Without it, `check` reports *Unknown node type*.
* Do not rename, remove or reorder ports and parameters of a node that is in use. Make a new type instead.

## Connections

Ports are identified by their index, starting from 0. An output can have many connections but an
input can only have one, and loops are not allowed (except with *iterate_buffer* nodes).

Grayscale (**f**), color (**rgb**) and **rgba** ports can be connected together, and so can **sdf3d** and
**sdf3dc** ports, and **tex3d** and **tex3d_gs** ports. All other types (**sdf2d**, **fill**, **v4v4**) can only be
connected to the same type.

## Parameter values

| Type | Value |
|---|---|
| float | A number, or a string with a GLSL expression such as "$time" or "0.5+0.5*sin($time)" (not in material nodes) |
| size | A power of two exponent: 10 is 1024x1024 |
| enum | The **index** of the value |
| boolean | true or false |
| color | { "type": "Color", "r": 1, "g": 1, "b": 1, "a": 1 } |
| gradient | { "type": "Gradient", "interpolation": 1, "points": [ { "pos": 0, "r": 0, "g": 0, "b": 0, "a": 1 } ] } where interpolation is 0 (constant), 1 (linear), 2 (smoothstep) or 3 (cubic) |
| curve | { "type": "Curve", "points": [ { "x": 0, "y": 0, "ls": 0, "rs": 1 }, { "x": 1, "y": 1, "ls": 1, "rs": 0 } ] } where ls and rs are the left and right slopes |
| polygon, polyline | { "type": "Polygon", "points": [ { "x": 0.2, "y": 0.2 }, { "x": 0.8, "y": 0.2 } ] } |

Look at the examples of *splines*, *pixels* and *custom_uv2* nodes for other types. Colors are sRGB
values between 0 and 1.
