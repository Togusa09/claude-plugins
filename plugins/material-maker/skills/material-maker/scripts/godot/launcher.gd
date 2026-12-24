extends Node

# Replaces the main scene of Material Maker (see override.cfg)

func _ready() -> void:
	var cli_script : GDScript = load(get_script().resource_path.get_base_dir().path_join("cli.gd"))
	# When started from the source code, the arguments include the path of this scene
	var args : PackedStringArray = Array(OS.get_cmdline_args()).filter(func(a): return not a.ends_with("launcher.tscn"))
	var command : String = cli_script.find_command(args)
	if command != "":
		if DisplayServer.get_name() != "headless":
			await cli_script.wait_for_rendering_device(get_tree())
		var cli : Node = cli_script.new()
		add_child(cli)
		get_tree().quit(await cli.run(command, args))
	elif "--export-material" in args and await cli_script.wait_for_rendering_device(get_tree()):
		add_child(load("res://parse_args.tscn").instantiate())
	else:
		print("ERROR: Nothing to do")
		get_tree().quit(1)
