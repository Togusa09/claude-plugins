# Custom shader nodes

When no node does what is needed, a node can be defined in the material itself, with type **shader** and
a **shader_model** object. For example:

```json
{
  "name": "rings",
  "type": "shader",
  "parameters": { "count": 8 },
  "shader_model": {
    "name": "Rings",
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

Custom nodes can be reused in several materials by saving them as *<type>.mmg* files in the *shared_nodes*
directory of the user data directory. Materials that use them can then only be opened on computers
where they are installed, so it is safer to define them in the material.

Nodes shared on the Material Maker website have type "website:<id>", and are downloaded when the
material is loaded.
