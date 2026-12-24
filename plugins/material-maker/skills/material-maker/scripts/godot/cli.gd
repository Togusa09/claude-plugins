extends Node

# Command line tools that make it possible to write materials without the user
# interface (from scripts or AI agents). See material_maker/doc/automation.rst.

const COMMANDS : Array[String] = [
	"--list-nodes", "--describe-node", "--check-material",
	"--render-preview", "--layout-material" ]

const VALUE_FIELDS : Dictionary = {
	Color=[ "r", "g", "b", "a" ],
	Gradient=[ "points" ],
	Curve=[ "points" ],
	Polygon=[ "points" ],
	Splines=[ "values" ],
	Pixels=[ "w", "h", "bpp", "pl", "px" ],
	Lattice=[ "size", "points" ],
}
const POINT_FIELDS : Dictionary = {
	Gradient=[ "pos", "r", "g", "b", "a" ],
	Curve=[ "x", "y", "ls", "rs" ],
	Polygon=[ "x", "y" ],
	Lattice=[ "x", "y" ],
}
const PARAMETER_VALUE_TYPES : Dictionary = {
	color="Color", gradient="Gradient", curve="Curve", polygon="Polygon",
	polyline="Polygon", splines="Splines", pixels="Pixels", lattice="Lattice"
}

const IGNORED_UNUSED_TYPES : Array[String] = [ "comment", "comment_line", "remote", "debug", "ios" ]

const RENDER_TIMEOUT_MS : int = 120000
const DEVICE_TIMEOUT_MS : int = 10000

var issues : Array[Dictionary] = []
var shader_errors : PackedStringArray = PackedStringArray()


static func find_command(args : PackedStringArray) -> String:
	for a in args:
		if a in COMMANDS:
			return a
	return ""

# Runs a command and returns the exit code
func run(command : String, args : PackedStringArray) -> int:
	var output : String = ""
	var size : int = 512
	var node_list : Array[String] = []
	var positional : Array[String] = []
	var i : int = 0
	while i < args.size():
		var a : String = args[i]
		if a in [ "-o", "--output", "--size", "--node" ]:
			i += 1
			if i >= args.size():
				return fail("Missing value for option "+a)
			match a:
				"--size":
					size = args[i].to_int()
				"--node":
					node_list.append(args[i])
				_:
					output = args[i]
		elif a != command:
			if a.begins_with("--"):
				return fail("Unknown option "+a)
			positional.append(a)
		i += 1
	if command != "--list-nodes" and positional.is_empty():
		return fail("%s needs at least one argument" % command)
	match command:
		"--list-nodes":
			return write_result(await list_nodes(positional), output)
		"--describe-node":
			return await describe_nodes(positional, output)
		"--check-material":
			return await check_materials(positional, output)
		"--render-preview":
			if size < 16 or size > 8192:
				return fail("--size must be between 16 and 8192")
			return await render_previews(positional, node_list, output, size)
		"--layout-material":
			if positional.size() != 1 or output == "":
				return fail("Usage: --layout-material <input_file> -o <output_file>")
			return layout_material(positional[0], output)
	return 1

func fail(message : String) -> int:
	print("ERROR: "+message)
	return 1

func write_result(text : String, output : String) -> int:
	if output == "":
		print(text)
		return 0
	var file : FileAccess = FileAccess.open(output, FileAccess.WRITE)
	if file == null:
		return fail("Cannot write file '%s'" % output)
	file.store_string(text+"\n")
	print("Result written to "+output)
	return 0


#region Node catalogue

static func load_json(path : String):
	var json : JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return null
	return json.data

static func get_library_file(file_name : String) -> String:
	var path : String = MMPaths.get_resource_dir().path_join("library").path_join(file_name)
	return path if FileAccess.file_exists(path) else "res://material_maker/library".path_join(file_name)

# All library items, without the fields that are only useful in the user interface
func get_library_items() -> Array[Dictionary]:
	var items : Array[Dictionary] = []
	var library = load_json(get_library_file("base.json"))
	if not library is Dictionary:
		print("ERROR: Cannot read the node library")
		return items
	for item in library.lib:
		for k in [ "icon", "icon_data", "display_name" ]:
			item.erase(k)
		items.append(item)
	for m in mm_loader.get_material_nodes():
		items.append({ type=m.name, name="Material", tree_item="Material/"+m.label })
	# Nodes that were installed by the user
	if DirAccess.dir_exists_absolute(MMLoader.SHARED_NODES_DIR):
		for f in DirAccess.get_files_at(MMLoader.SHARED_NODES_DIR):
			var node_type : String = f.get_basename()
			if f.get_extension() == "mmg" and not items.any(func(item): return item.type == node_type):
				items.append({ type=node_type, name=node_type, tree_item="User/"+node_type })
	return items

func get_definition(item : Dictionary) -> Dictionary:
	if item.has("nodes") or not mm_loader.predefined_generators.has(item.type):
		return item
	return mm_loader.predefined_generators[item.type]

static func get_definition_ports(definition : Dictionary, inputs : bool) -> Array:
	if definition.has("nodes"):
		for n in definition.nodes:
			if n.name == ("gen_inputs" if inputs else "gen_outputs"):
				return n.ports
	elif definition.has("shader_model"):
		return definition.shader_model.get("inputs" if inputs else "outputs", [])
	return []

static func get_ports_signature(ports : Array) -> String:
	var rv : PackedStringArray = PackedStringArray()
	for i in ports.size():
		var port_name : String = ports[i].get("name", "")
		if port_name == "":
			port_name = ports[i].get("shortdesc", "")
		rv.append("%d:%s%s" % [ i, port_name+":" if port_name != "" else "", ports[i].get("type", "?") ])
	return ", ".join(rv)

static func get_definition_description(definition : Dictionary) -> String:
	var source : Dictionary = definition.get("shader_model", definition)
	var description = source.get("longdesc", "")
	if description is String and description != "":
		return description.replace("\n", " ")
	description = source.get("shortdesc", "")
	return description if description is String else ""

func list_nodes(search : Array[String]) -> String:
	var aliases = load_json(get_library_file("aliases.json"))
	if not aliases is Dictionary:
		aliases = {}
	# Items that share a type are presets of the same node
	var lines : PackedStringArray = PackedStringArray()
	var entries : Dictionary = {}
	for item in get_library_items():
		var key : String = item.tree_item if item.has("nodes") else item.type
		if not entries.has(key):
			entries[key] = { item=item, paths=[] }
		entries[key].paths.append(item.tree_item)
	for key in entries.keys():
		var entry : Dictionary = entries[key]
		var definition : Dictionary = get_definition(entry.item)
		var line : String = key
		if entry.item.has("nodes"):
			line += " | template"
		else:
			line += " | "+", ".join(entry.paths)
		var inputs : Array = get_definition_ports(definition, true)
		var outputs : Array = get_definition_ports(definition, false)
		var description : String = get_definition_description(definition)
		if definition.type == "material_export":
			outputs = []
		elif not definition.has("nodes") and not definition.has("shader_model"):
			# Nodes that are implemented in the engine
			var generator : MMGenBase = await mm_loader.create_gen(definition.duplicate(true))
			if generator != null:
				generator.init_parameters()
				inputs = generator.get_input_defs()
				outputs = generator.get_output_defs()
				description = generator.get_description().replace("\n", " ")
				generator.free()
		line += " | in(%s) out(%s) | %s" % [ get_ports_signature(inputs), get_ports_signature(outputs), description ]
		var searchable : String = line
		for path in entry.paths:
			searchable += " "+aliases.get(path, "")
		if search.all(func(s): return searchable.containsn(s)):
			lines.append(line)
	lines.sort()
	return "\n".join(lines)

func describe_nodes(names : Array[String], output : String) -> int:
	var items : Array[Dictionary] = get_library_items()
	var rv : Array[Dictionary] = []
	for n in names:
		var matches : Array[Dictionary] = items.filter(func(item): return item.type == n and not item.has("nodes"))
		if matches.is_empty():
			matches = items.filter(func(item): return item.tree_item == n)
		if matches.is_empty() and mm_loader.predefined_generators.has(n):
			matches = [ { type=n, name=n } ]
		if matches.is_empty():
			var candidates : Array = items.map(func(item): return item.tree_item if item.has("nodes") else item.type)
			return fail("Unknown node type '%s'%s" % [ n, suggest(n, candidates) ])
		rv.append(await describe_node(matches))
	return write_result(JSON.stringify(rv, "  ", false), output)

func describe_node(items : Array[Dictionary]) -> Dictionary:
	var item : Dictionary = items[0]
	var rv : Dictionary = { type=item.type }
	if item.has("tree_item"):
		rv.library_path = item.tree_item
	else:
		rv.warning = "Not in the library: internal node, or old version of another node"
	var graph : MMGenGraph = MMGenGraph.new()
	var node_data : Dictionary = item.duplicate(true)
	if item.type != "custom":
		# Do not use the values of a preset as default values
		if not item.has("nodes"):
			node_data.erase("parameters")
		var generator : MMGenBase = await mm_loader.create_gen(node_data)
		if generator == null:
			return rv
		graph.add_generator(generator)
		add_child(graph)
		rv.label = generator.get_type_name()
		rv.description = generator.get_description()
		rv.uses_seed = generator.has_randomness()
		rv.inputs = describe_ports(generator.get_input_defs())
		rv.outputs = describe_ports(generator.get_output_defs())
		if generator is MMGenShader and generator.is_generic():
			rv.variadic = "Set \"generic_size\": N in the node (next to \"parameters\") to repeat N times the inputs, outputs and parameters whose name ends with 1"
		rv.parameters = []
		for p in generator.get_parameter_defs():
			rv.parameters.append(describe_parameter(p, generator))
		if generator is MMGenMaterial:
			rv.export_targets = generator.get_export_profiles()
		graph.queue_free()
	rv.examples = {}
	for i in items:
		if i.has("tree_item") and (i.has("parameters") or i.has("nodes") or i.has("shader_model")):
			var example : Dictionary = i.duplicate(true)
			example.erase("tree_item")
			rv.examples[i.tree_item] = example
	return rv

static func describe_ports(ports : Array) -> Array:
	var rv : Array = []
	for i in ports.size():
		var port : Dictionary = { port=i }
		for k in [ "name", "label", "type", "shortdesc", "longdesc", "default" ]:
			if str(ports[i].get(k, "")) != "":
				port[k] = ports[i][k]
		rv.append(port)
	return rv

static func describe_parameter(p : Dictionary, generator : MMGenBase) -> Dictionary:
	var rv : Dictionary = {}
	for k in [ "name", "label", "type", "shortdesc", "longdesc", "min", "max", "step" ]:
		if str(p.get(k, "")) != "":
			rv[k] = p[k]
	match p.type:
		"enum":
			rv.values = {}
			for i in p.values.size():
				rv.values[str(i)] = get_enum_value_name(p.values[i])
		"size":
			rv.min = p.first
			rv.max = p.last
			rv.meaning = "power of two exponent, 10 is 1024x1024"
	if generator.parameters.has(p.name):
		rv.value_if_omitted = MMType.serialize_value(generator.parameters[p.name])
	elif p.has("default"):
		rv.value_if_omitted = p.default
	return rv

static func get_enum_value_name(value) -> String:
	return str(value.name) if value is Dictionary else str(value)

static func suggest(s : String, candidates : Array) -> String:
	var best : String = ""
	var best_similarity : float = 0.4
	for c in candidates:
		var similarity : float = s.similarity(c)
		if similarity > best_similarity:
			best_similarity = similarity
			best = c
	return "" if best == "" else ", did you mean '%s'?" % best

#endregion

#region Check

func add_issue(level : String, location : String, message : String) -> void:
	issues.append({ level=level, location=location, message=message })

# Logger interface, used to collect shader errors
func write(_level : String, message : String) -> void:
	shader_errors.append(message)

func check_materials(files : Array[String], output : String) -> int:
	var rv : Array[Dictionary] = []
	var valid : bool = true
	var has_device : bool = await wait_for_rendering_device(get_tree())
	mm_logger.set_logger(self)
	for f in files:
		issues = []
		shader_errors.clear()
		var graph : MMGenGraph = await load_checked(f)
		if graph != null:
			if has_errors():
				add_issue("info", "", "Shaders were not checked because of the errors above")
			elif not has_device:
				add_issue("info", "", "Shaders were not checked: no rendering device (do not use --headless)")
			else:
				await check_shaders(graph)
			await release_graph(graph)
		valid = valid and not has_errors()
		rv.append({ file=f, valid=not has_errors(), issues=issues })
	mm_logger.set_logger(null)
	var status : int = write_result(JSON.stringify(rv, "  ", false), output)
	return status if valid else 1

func has_errors() -> bool:
	return issues.any(func(issue): return issue.level == "error")

# Loads a file, and reports everything the loader would silently ignore
func load_checked(file_name : String) -> MMGenGraph:
	if not FileAccess.file_exists(file_name):
		add_issue("error", "", "File not found")
		return null
	var json : JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(file_name)) != OK:
		add_issue("error", "line %d" % json.get_error_line(), "Invalid JSON: "+json.get_error_message())
		return null
	if not json.data is Dictionary or not json.data.get("nodes") is Array:
		add_issue("error", "", "The document must be an object with a \"nodes\" array and a \"connections\" array")
		return null
	var data : Dictionary = MMLoader.replace_arrays_with_multiline_strings(json.data)
	# Connections and invalid items are removed because they could break the loader
	var connections : Dictionary = {}
	sanitize_graph(data, "", connections)
	mm_loader.current_project_path = file_name.get_base_dir()
	var graph : MMGenBase = await mm_loader.create_gen(data.duplicate(true))
	mm_loader.current_project_path = ""
	if not graph is MMGenGraph:
		add_issue("error", "", "The document is not a material graph")
		return null
	add_child(graph)
	check_graph(graph, data, "", connections)
	check_terminals(graph, data)
	return graph

static func has_fields(d, fields : Array) -> bool:
	return d is Dictionary and fields.all(func(f): return d.has(f))

func sanitize_graph(graph : Dictionary, path : String, connections : Dictionary) -> void:
	connections[path] = []
	var graph_connections = graph.get("connections", [])
	if graph_connections is Array:
		for c in graph_connections:
			if has_fields(c, [ "from", "from_port", "to", "to_port" ]) and c.from is String and c.to is String and is_index(c.from_port) and is_index(c.to_port):
				connections[path].append(c)
			else:
				add_issue("error", path, "Connection %s must have from (node name), from_port (index), to (node name) and to_port (index)" % JSON.stringify(c))
	else:
		add_issue("error", path, "\"connections\" must be an array")
	graph.connections = []
	var nodes : Array = []
	var names : Dictionary = {}
	for n in graph.nodes:
		if not has_fields(n, [ "name", "type" ]) or not n.name is String or not n.type is String or n.name == "":
			add_issue("error", path, "Each node must be an object with a \"name\" and a \"type\": "+JSON.stringify(n).left(100))
			continue
		var location : String = path+n.name
		if n.name.validate_node_name() != n.name:
			add_issue("error", location, "Node names cannot contain . : @ / \" or %")
			continue
		if names.has(n.name):
			add_issue("error", location, "Several nodes have this name")
			continue
		names[n.name] = true
		if n.has("node_position") and not has_fields(n.node_position, [ "x", "y" ]):
			add_issue("error", location, "\"node_position\" must be an object with x and y")
			n.erase("node_position")
		if n.has("parameters"):
			if n.parameters is Dictionary:
				for p in n.parameters.keys():
					var error : String = get_value_error(n.parameters[p])
					if error != "":
						add_issue("error", location, "Parameter '%s': %s" % [ p, error ])
						n.parameters.erase(p)
			else:
				add_issue("error", location, "\"parameters\" must be an object")
				n.erase("parameters")
		if n.type == "remote" and not n.get("widgets") is Array:
			add_issue("error", location, "Remote nodes must have a \"widgets\" array")
			continue
		if n.type == "ios" and not n.get("ports") is Array:
			add_issue("error", location, "\"ios\" nodes must have a \"ports\" array")
			continue
		if n.type == "shader" and not n.get("shader_model") is Dictionary:
			add_issue("error", location, "\"shader\" nodes must have a \"shader_model\" object")
			continue
		if n.get("shader_model") is Dictionary and not check_shader_model(n.shader_model, location):
			continue
		if n.has("nodes") and n.nodes is Array:
			sanitize_graph(n, location+"/", connections)
		nodes.append(n)
	graph.nodes = nodes

func check_shader_model(model : Dictionary, location : String) -> bool:
	var valid : bool = true
	for k in [ "inputs", "parameters", "outputs" ]:
		if not model.has(k):
			model[k] = []
		if not model[k] is Array:
			add_issue("error", location, "shader_model.%s must be an array" % k)
			return false
	for p in model.inputs:
		if not has_fields(p, [ "name", "type", "default" ]):
			add_issue("error", location, "Shader inputs must have a name, a type and a default: "+JSON.stringify(p))
			valid = false
	for p in model.parameters:
		if not has_fields(p, [ "name", "label", "type" ]):
			add_issue("error", location, "Shader parameters must have a name, a label and a type: "+JSON.stringify(p))
			valid = false
	for p in model.outputs:
		if not has_fields(p, [ "type" ]) or not mm_io_types.types.has(p.type) or not p.has(p.type):
			add_issue("error", location, "Shader outputs must have a type, and an expression in the field named after the type: "+JSON.stringify(p))
			valid = false
	return valid

static func is_index(v) -> bool:
	return (v is float or v is int) and v >= 0 and v == floor(v)

# Checks values that would make the loader fail
static func get_value_error(v) -> String:
	if not v is Dictionary:
		return ""
	if not v.has("type"):
		return "" if has_fields(v, VALUE_FIELDS.Color) else "object values must have a \"type\""
	if not VALUE_FIELDS.has(v.type):
		return "unknown value type '%s'" % v.type
	if not has_fields(v, VALUE_FIELDS[v.type]):
		return "%s values must have fields %s" % [ v.type, ", ".join(VALUE_FIELDS[v.type]) ]
	if POINT_FIELDS.has(v.type):
		if not v.points is Array or v.points.is_empty():
			return "points must be a non-empty array"
		for p in v.points:
			if not has_fields(p, POINT_FIELDS[v.type]):
				return "%s points must have fields %s" % [ v.type, ", ".join(POINT_FIELDS[v.type]) ]
	return ""

func check_graph(graph : MMGenGraph, data : Dictionary, path : String, connections : Dictionary) -> void:
	var library_types : Dictionary = {}
	for item in get_library_items():
		library_types[item.type] = true
	for n in data.nodes:
		var location : String = path+n.name
		var generator : MMGenBase = graph.get_node_or_null(NodePath(n.name))
		if generator == null:
			var candidates : Array = library_types.keys()
			add_issue("error", location, "Unknown node type '%s'%s (use --list-nodes)" % [ n.type, suggest(n.type, candidates) ])
			continue
		if n.has("nodes") and generator is MMGenGraph:
			check_graph(generator, n, location+"/", connections)
		elif generator.is_template() and not library_types.has(n.type):
			add_issue("warning", location, "'%s' is not in the library: it is an internal node or an old version of another one" % n.type)
		check_parameters(generator, n, location)
		if generator.has_randomness() and not [ "seed", "seed_int", "seed_value" ].any(func(k): return n.has(k)):
			add_issue("warning", location, "No \"seed_int\": the seed will depend on the position of the node, and all nodes that have no position share the same seed")
	for c in connections[path]:
		check_connection(graph, c, path)

func check_parameters(generator : MMGenBase, node_data : Dictionary, location : String) -> void:
	var values : Dictionary = node_data.get("parameters", {})
	var defs : Dictionary = {}
	for p in generator.get_parameter_defs():
		defs[p.name] = p
	for n in values.keys():
		if not defs.has(n):
			add_issue("warning", location, "Unknown parameter '%s' is ignored%s" % [ n, suggest(n, defs.keys()) ])
			continue
		var error : String = get_parameter_error(defs[n], values[n], generator)
		if error != "":
			add_issue("error", location, "Parameter '%s' %s" % [ n, error ])
		elif defs[n].type == "float" and not values[n] is String:
			if values[n] < defs[n].get("min", -INF) or values[n] > defs[n].get("max", INF):
				add_issue("warning", location, "Parameter '%s' is outside its usual range (%s to %s)" % [ n, defs[n].min, defs[n].max ])

static func get_parameter_error(p : Dictionary, v, generator : MMGenBase) -> String:
	match p.type:
		"float":
			if v is String and not generator.accept_float_expressions():
				return "must be a number, this node does not accept expressions"
			if not (v is float or v is int or v is String):
				return "must be a number or an expression"
		"size":
			if not is_index(v) or v < p.first or v > p.last:
				return "must be a power of two exponent between %d and %d" % [ p.first, p.last ]
		"enum":
			if not is_index(v) or v >= p.values.size():
				return "must be an index between 0 and %d (%s)" % [ p.values.size()-1, ", ".join(p.values.map(get_enum_value_name)) ]
		"boolean":
			if not (v is bool or v is float or v is int):
				return "must be a boolean"
		_:
			if PARAMETER_VALUE_TYPES.has(p.type):
				var value_type : String = PARAMETER_VALUE_TYPES[p.type]
				var legacy : bool = value_type == "Gradient" and v is Array or value_type == "Color" and has_fields(v, VALUE_FIELDS.Color)
				if not legacy and not (v is Dictionary and v.get("type") == value_type):
					return "must be an object of type "+value_type
	return ""

func check_connection(graph : MMGenGraph, c : Dictionary, path : String) -> void:
	var location : String = "%s%s:%d -> %s%s:%d" % [ path, c.from, c.from_port, path, c.to, c.to_port ]
	var from : MMGenBase = graph.get_node_or_null(NodePath(c.from))
	var to : MMGenBase = graph.get_node_or_null(NodePath(c.to))
	if from == null or to == null:
		add_issue("error", location, "Node '%s' does not exist" % (c.from if from == null else c.to))
		return
	var outputs : Array = from.get_output_defs()
	var inputs : Array = to.get_input_defs()
	if c.from_port >= outputs.size():
		add_issue("error", location, "'%s' only has %d output(s)" % [ c.from, outputs.size() ])
		return
	if c.to_port >= inputs.size():
		add_issue("error", location, "'%s' only has %d input(s)" % [ c.to, inputs.size() ])
		return
	var output_type : String = outputs[c.from_port].type
	var input_type : String = inputs[c.to_port].type
	var output_slot : int = mm_io_types.types[output_type].slot_type
	var input_slot : int = mm_io_types.types[input_type].slot_type
	if output_slot != input_slot and output_slot != 42 and input_slot != 42:
		add_issue("error", location, "Cannot connect an output of type %s to an input of type %s" % [ output_type, input_type ])
		return
	if graph.get_connected_inputs(to).any(func(p): return p == c.to_port):
		add_issue("error", location, "This input is already connected")
		return
	if to is MMGenMaterial and output_type == "f" and str(inputs[c.to_port].name).begins_with("normal"):
		add_issue("warning", location, "This input needs a normal map, not a height map: use a normal_map2 node")
	if not graph.connect_children(from, int(c.from_port), to, int(c.to_port)):
		add_issue("error", location, "This connection creates a loop")

func check_terminals(graph : MMGenGraph, data : Dictionary) -> void:
	var terminals : Array[String] = []
	for n in data.nodes:
		var type : String = n.type
		if mm_loader.predefined_generators.has(type):
			type = mm_loader.predefined_generators[type].type
		if type == "material_export":
			if n.name != "Material":
				add_issue("error", n.name, "The material node must be named \"Material\"")
			terminals.append(n.name)
		elif type in [ "export", "autoexport" ]:
			terminals.append(n.name)
	if terminals.is_empty():
		add_issue("error", "", "Nothing would be exported: add a material node named \"Material\"")
		return
	# Portals are connected by name, and missing connections were already reported
	if has_errors() or data.nodes.any(func(n): return n.type == "portal"):
		return
	var used : Array[String] = terminals.duplicate()
	var position : int = 0
	while position < used.size():
		for c in graph.connections:
			if c.to == used[position] and not String(c.from) in used:
				used.append(String(c.from))
		position += 1
	for n in data.nodes:
		if not n.name in used and not n.type in IGNORED_UNUSED_TYPES:
			add_issue("warning", n.name, "This node is not used by the material")

func check_shaders(graph : MMGenGraph) -> void:
	# Everything the material uses is compiled when it is loaded. This only leaves
	# custom shaders that may not be connected, and export nodes.
	var outputs : Array = []
	collect_custom_shader_outputs(graph, outputs)
	for c in graph.get_children():
		if c is MMGenExport:
			var source : MMGenBase.OutputPort = c.get_source(0)
			if source != null:
				outputs.append([ source.generator, source.output_index ])
	var rendered : bool = await wait_for_rendering()
	add_shader_issues("")
	for o in outputs:
		var image : Image = await o[0].render_output(o[1], Vector2i(16, 16))
		if image == null or image.is_empty():
			rendered = false
		add_shader_issues("%s:%d" % [ o[0].get_hier_name(), o[1] ])
	if not rendered and not has_errors():
		add_issue("error", "", "Some nodes could not be rendered")

# Associates errors to the node that contains the code. The same code is compiled
# for all nodes that use it, so errors are only reported once.
func add_shader_issues(default_location : String) -> void:
	var regex : RegEx = RegEx.create_from_string("In \\[\\[type:nodesection,node:([^,]*),.*section:(\\w+)\\]\\]: (.*)")
	var found : bool = false
	for error in shader_errors:
		var result : RegExMatch = regex.search(error)
		if result == null:
			continue
		found = true
		var message : String = "GLSL error in %s: %s" % [ result.strings[2], result.strings[3] ]
		if not issues.any(func(i): return i.location == result.strings[1] and i.message == message):
			add_issue("error", result.strings[1], message)
	if not found and not shader_errors.is_empty():
		add_issue("error", default_location, "\n".join(shader_errors))
	shader_errors.clear()

func collect_custom_shader_outputs(graph : MMGenGraph, outputs : Array) -> void:
	for c in graph.get_children():
		if c is MMGenGraph and not c.is_template():
			collect_custom_shader_outputs(c, outputs)
		elif c is MMGenShader and not c is MMGenMaterial and not c.is_template():
			for i in c.get_output_defs().size():
				outputs.append([ c, i ])

#endregion

#region Render

static func wait_for_rendering_device(tree : SceneTree) -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	var timeout : int = Time.get_ticks_msec() + DEVICE_TIMEOUT_MS
	while mm_renderer.rendering_device == null:
		if Time.get_ticks_msec() > timeout:
			return false
		await tree.process_frame
	return true

# Waits until buffers are up to date, returns false if some of them cannot be rendered
func wait_for_rendering() -> bool:
	var timeout : int = Time.get_ticks_msec() + RENDER_TIMEOUT_MS
	var idle_frames : int = 0
	while idle_frames < 10:
		if Time.get_ticks_msec() > timeout:
			return false
		var busy : bool = mm_deps.updating or mm_deps.update_scheduled
		for b in mm_deps.buffers.values():
			if b.status in [ MMDepsBuffer.Updating, MMDepsBuffer.UpdatingInvalidated ] or b.status == MMDepsBuffer.Invalidated and b.pending_dependencies == 0:
				busy = true
		idle_frames = 0 if busy else idle_frames+1
		await get_tree().process_frame
	return not mm_deps.buffers.values().any(func(b): return b.status == MMDepsBuffer.Error)

const MMDepsBuffer = preload("res://addons/material_maker/engine/dependencies.gd").Buffer

# Deleting a graph while its buffers are updated would block mm_deps forever
func release_graph(graph : MMGenGraph) -> void:
	await wait_for_rendering()
	graph.queue_free()
	await get_tree().process_frame

func render_previews(files : Array[String], node_list : Array[String], output : String, size : int) -> int:
	if not await wait_for_rendering_device(get_tree()):
		return fail("No rendering device (do not use --headless)")
	if output == "":
		output = "."
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		return fail("Cannot create directory '%s'" % output)
	var status : int = 0
	for f in files:
		issues = []
		var graph : MMGenGraph = await load_checked(f)
		for issue in issues:
			if issue.level == "error":
				print("ERROR: %s: %s: %s" % [ f, issue.location, issue.message ])
		if graph == null or has_errors():
			status = 1
			continue
		if not await wait_for_rendering():
			status = fail("%s: some buffers could not be rendered" % f)
		var prefix : String = output.path_join(f.get_file().get_basename())
		if node_list.is_empty():
			if not await render_lit_preview(graph, prefix+"_preview.png", size):
				status = 1
		for n in node_list:
			if not await render_node(graph, n, prefix, size):
				status = 1
		await release_graph(graph)
	return status

func save_image(image : Image, file_name : String) -> bool:
	if image == null or image.is_empty():
		fail("Cannot render "+file_name)
		return false
	image.convert(Image.FORMAT_RGBA8)
	if image.save_png(file_name) != OK:
		fail("Cannot write "+file_name)
		return false
	print("Rendered "+file_name)
	return true

func render_node(graph : MMGenGraph, node_name : String, prefix : String, size : int) -> bool:
	var output_index : int = 0
	if node_name.contains(":"):
		output_index = node_name.get_slice(":", 1).to_int()
		node_name = node_name.get_slice(":", 0)
	var generator : MMGenBase = graph.get_node_or_null(NodePath(node_name)) as MMGenBase
	if generator == null or output_index < 0 or output_index >= generator.get_output_defs().size():
		fail("No output %d in node '%s'" % [ output_index, node_name ])
		return false
	if generator is MMGenGraph:
		var source : MMGenBase.OutputPort = generator.get_port_source("gen_outputs", output_index)
		if source == null:
			fail("Output %d of node '%s' is not connected" % [ output_index, node_name ])
			return false
	var image : Image = await generator.render_output(output_index, Vector2i(size, size))
	return save_image(image, "%s_%s_%d.png" % [ prefix, node_name.replace("/", "_"), output_index ])

# Shows the material on a sphere, and on a plane where it is repeated twice so seams are visible
func render_lit_preview(graph : MMGenGraph, file_name : String, size : int) -> bool:
	var generator : MMGenMaterial = graph.get_node_or_null(^"Material") as MMGenMaterial
	if generator == null:
		fail("There is no material node to preview")
		return false
	var viewport : SubViewport = SubViewport.new()
	viewport.size = Vector2i(2*size, size)
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var environment : Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.2, 0.2, 0.2)
	environment.sky = Sky.new()
	environment.sky.sky_material = PanoramaSkyMaterial.new()
	environment.sky.sky_material.panorama = load("res://material_maker/environments/hdris/photo_studio_01_1k.hdr")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.ambient_light_energy = 0.6
	var world_environment : WorldEnvironment = WorldEnvironment.new()
	world_environment.environment = environment
	viewport.add_child(world_environment)
	var light : DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, -50, 0)
	light.light_energy = 0.7
	viewport.add_child(light)
	var camera : Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.0
	camera.position.z = 5.0
	viewport.add_child(camera)
	var sphere : SphereMesh = SphereMesh.new()
	sphere.radius = 0.95
	sphere.height = 1.9
	var plane : PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(1.9, 1.9)
	plane.orientation = PlaneMesh.FACE_Z
	var materials : Array = []
	for m in [ [ sphere, -1.0, Vector3(4, 2, 1) ], [ plane, 1.0, Vector3(2, 2, 1) ] ]:
		var material : ShaderMaterial = ShaderMaterial.new()
		material.shader = Shader.new()
		material.set_shader_parameter("uv1_scale", m[2])
		var instance : MeshInstance3D = MeshInstance3D.new()
		instance.mesh = m[0]
		instance.position.x = m[1]
		instance.material_override = material
		viewport.add_child(instance)
		materials.append(material)
	add_child(viewport)
	generator.set_3d_previews({ viewport: materials } as Dictionary[Node, Array])
	generator.update()
	await wait_for_rendering()
	await generator.update_materials(materials)
	for i in 5:
		await RenderingServer.frame_post_draw
	var image : Image = viewport.get_texture().get_image()
	generator.external_previews.erase(viewport)
	viewport.queue_free()
	return save_image(image, file_name)

#endregion

#region Layout

# Gives a position to nodes, so generated graphs are readable in the user interface.
func layout_material(input : String, output : String) -> int:
	var json : JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(input)) != OK:
		return fail("%s, line %d: %s" % [ input, json.get_error_line(), json.get_error_message() ])
	if not json.data is Dictionary or not json.data.get("nodes") is Array or not json.data.get("connections", []) is Array:
		return fail("'%s' is not a material graph" % input)
	var data : Dictionary = MMLoader.replace_arrays_with_multiline_strings(json.data)
	if not layout_graph(data):
		return fail("Invalid nodes or connections, use --check-material")
	return write_result(MMLoader.dict_tree_to_string(data), output)

func layout_graph(graph : Dictionary) -> bool:
	var depths : Dictionary = {}
	for n in graph.nodes:
		if not has_fields(n, [ "name" ]):
			return false
		depths[n.name] = 0
		if n.get("nodes") is Array and not layout_graph(n):
			return false
	if graph.nodes.all(func(n): return n.has("node_position")):
		return true
	# The depth of a node is its longest path to the end of the graph. The number of
	# iterations is limited because iterate buffers create loops.
	for i in graph.nodes.size():
		var changed : bool = false
		for c in graph.get("connections", []):
			if not has_fields(c, [ "from", "to" ]) or not depths.has(c.from) or not depths.has(c.to):
				return false
			if depths[c.from] <= depths[c.to] and depths[c.to] < graph.nodes.size():
				depths[c.from] = depths[c.to]+1
				changed = true
		if not changed:
			break
	var rows : Dictionary = {}
	for n in graph.nodes:
		if not [ "seed", "seed_int", "seed_value" ].any(func(k): return n.has(k)):
			# The default seed depends on the position: keep its current value
			var position : Dictionary = n.get("node_position", { x=0, y=0 })
			n.seed = ((int(position.x) * 0x1f1f1f1f) ^ int(position.y)) % 65536
		var depth : int = depths[n.name]
		n.node_position = { x=-350*depth, y=300*rows.get(depth, 0) }
		rows[depth] = rows.get(depth, 0)+1
	return true

#endregion
