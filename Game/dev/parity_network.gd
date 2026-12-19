extends SceneTree
## Parity test 2, the game's half (SPEC.md 12.3): a brain file read through the strict BrainLoader, each of the
## inputs given to neural_net.gd, the 8 outputs written down. tools/parity/parity_network.py compares them with
## the Python readers.
##   tools/godot.sh --headless --path Game -s res://dev/parity_network.gd -- --brain=<file> --inputs=<file> --out=<file>


func _initialize() -> void:
	var options: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var parts: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
			options[parts[0]] = parts[1]
	var brain: NeuralNet = BrainLoader.load_file(options.get("brain", ""))
	if brain == null:
		quit(2)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(options.get("inputs", "")))
	if not parsed is Dictionary:
		push_error("parity_network: no inputs file")
		quit(2)
		return
	var outputs: Array = []
	for row: Variant in (parsed as Dictionary)["inputs"]:
		var input: PackedFloat32Array = PackedFloat32Array()
		for value: Variant in row:
			input.append(float(value))
		outputs.append(Array(brain.forward(input)))
	var file: FileAccess = FileAccess.open(options.get("out", "net_game.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"layers": brain.sizes(), "outputs": outputs}))
	file.close()
	print("PARITY_NETWORK %d inputs, layers %s" % [outputs.size(), str(brain.sizes())])
	quit()
