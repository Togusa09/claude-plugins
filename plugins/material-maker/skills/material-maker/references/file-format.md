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
      "seed_int": 1234,
      "parameters": { "rows": 6, "columns": 3, "mortar": 0.1, "bevel": 0.1 }
    },
    {
      "name": "random",
      "type": "fill_to_random_grey2",
      "seed_int": 5678,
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
  without position nor seed generate the same image.
* Always define **size** parameters: the value that is used when they are omitted may be small.
* **generic_size** is the number of repetitions of variadic nodes, whose port names contain *#* in the
  node list. For example, a *blend2* node with "generic_size": 2 has inputs 0 (background),
  1 and 2 (layer 1 and its opacity), 3 and 4 (layer 2 and its opacity), and parameters
  *blend_type1*, *amount1*, *blend_type2* and *amount2*.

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
