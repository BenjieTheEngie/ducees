extends SceneTree

## Run with the same official Godot version used to export the playtest.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		quit(2)
		return
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null:
		quit(1)
		return
	file.store_line("Duckees  /  Engine and third-party notices")
	file.store_line("Made with Godot " + str(Engine.get_version_info().string))
	file.store_line("https://godotengine.org/license/\n")
	file.store_line(Engine.get_license_text())
	var components := Engine.get_copyright_info()
	var licenses := Engine.get_license_info()
	for component in components:
		file.store_line("\n" + str(component.name))
		for part in component.parts:
			file.store_line("Files  " + ", ".join(part.files))
			file.store_line("\n".join(part.copyright))
			file.store_line("License  " + str(part.license))
	for key in licenses:
		file.store_line("\n" + str(key) + "\n" + str(licenses[key]))
	file.close()
	print("Duckees notices written for ", components.size(), " components and ", licenses.size(), " licenses")
	quit(0 if components.size() > 0 and licenses.size() > 0 else 1)
