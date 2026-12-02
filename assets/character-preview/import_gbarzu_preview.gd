@tool
extends EditorScenePostImport

# Godot's scene importer can retain glTF COLOR_0 without enabling its use as albedo.
# Correct that for the gbarzu preview, without touching other assets.
func _post_import(scene: Node) -> Object:
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		if instance.mesh == null:
			continue
		for surface in instance.mesh.get_surface_count():
			var arrays := instance.mesh.surface_get_arrays(surface)
			var colors: Variant = arrays[Mesh.ARRAY_COLOR]
			var original := instance.mesh.surface_get_material(surface) as StandardMaterial3D
			if not colors is PackedColorArray or colors.is_empty() or original == null:
				continue
			var painted := original.duplicate() as StandardMaterial3D
			painted.vertex_color_use_as_albedo = true
			painted.vertex_color_is_srgb = false
			instance.mesh.surface_set_material(surface, painted)
	return scene

