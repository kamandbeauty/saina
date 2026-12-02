extends SceneTree

const Plate = preload("res://saina-zone-plates.gd")

func _initialize() -> void:
	var art := Plate.world_size(Vector2(2048, 1536), 4.0, 0)
	if not verify(is_equal_approx(art.x / art.y, 4.0 / 3.0), "Plate retains its original aspect ratio"):
		return
	var room := Rect2(Vector2.ZERO, Vector2(900, 500))
	var ortho := Plate.fit_ortho(art, room.size)
	var anchor := Vector2(450, 250 + art.y * (Plate.anchor_for(0).y - 0.50) * 500 / ortho)
	var rect := Plate.draw_rect(anchor, art, Vector2.ONE * 500 / ortho, 0)
	if not verify(rect.get_center().is_equal_approx(room.get_center()), "Initial picture centers while the floor stays anchored"):
		return
	if not verify(rect.size.x <= 576.01 and rect.size.y <= 440.01, "Initial picture fits between HUD rails"):
		return
	var dragged := anchor + Vector2(70, -23)
	var magnified := Plate.draw_rect(dragged, art, Vector2.ONE * 750 / ortho, 0)
	if not verify((magnified.position + magnified.size * Plate.anchor_for(0)).is_equal_approx(dragged), "Pan and pinch keep plate floor and 3D floor coincident"):
		return
	if not verify(Plate.path_for(-1).is_empty() and Plate.path_for(2).is_empty() and not Plate.path_for(0).is_empty() and not Plate.path_for(1).is_empty(), "Only the two authored districts offer art"):
		return
	if not verify(not Plate.anchor_for(0).is_equal_approx(Plate.anchor_for(1)) and not Plate.world_size(Vector2(1448, 1086), 4.0, 1).is_equal_approx(art), "Each artwork has its own calibrated floor"):
		return
	print("Zone plate tests passed (6 checks).")
	quit(0)

func verify(ok: bool, detail: String) -> bool:
	if not ok:
		push_error(detail)
		quit(1)
	return ok
