extends SceneTree
## Offline artwork bake only. Run from the checkout:
## godot --headless --path . --script tools/darken_power_v20_rockets.gd

func _initialize() -> void:
	for direction: String in ["horizontal", "vertical"]:
		var file := "rocket-%s.webp" % direction
		var art := Image.load_from_file("res://assets/power-v19/" + file)
		var is_vertical := direction == "vertical"
		if art == null or art.get_size() != Vector2i(256, 256):
			push_error("Missing or unexpected approved art: " + file)
			quit(1)
			return
		var used := art.get_used_rect()
		for y: int in range(used.position.y, used.end.y):
			for x: int in range(used.position.x, used.end.x):
				var c := art.get_pixel(x, y)
				if c.a == 0.0:
					continue
				var along: float = float(used.end.y - 1 - y) / float(used.size.y - 1) if is_vertical else float(x - used.position.x) / float(used.size.x - 1)
				var gold_mask := smoothstep(0.018, 0.125, c.r - c.b) * smoothstep(0.01, 0.075, c.g - c.b)
				var preserve_end := maxf(1.0 - smoothstep(0.021, 0.042, along), smoothstep(0.940, 0.968, along))
				var amount := gold_mask * (1.0 - preserve_end)
				if amount <= 0.0:
					continue
				# Keep the engraving, bevel and original lightness ordering, but map warm
				# metal to smokey graphite rather than filling it with a flat black mask.
				var luma := c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722
				var graphite := 0.024 + luma * 0.28 + pow(luma, 8.0) * 0.18
				var neutral := Color(graphite * 0.95, graphite, graphite * 1.10, c.a)
				art.set_pixel(x, y, c.lerp(neutral, amount))
		var err := art.save_webp("res://assets/power-v20/" + file, false)
		if err != OK:
			push_error("Couldn't save " + file + ": " + error_string(err))
			quit(1)
			return
		print("Baked " + file + ": " + str(art.get_used_rect()))
	quit()
