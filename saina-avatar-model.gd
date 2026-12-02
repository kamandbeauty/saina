extends RefCounted

const ORIGINAL := preload("res://assets/saina-3d.glb")
const PREVIEW_PATH := "res://assets/character-preview/saina-gbarzu-preview.glb"
const CREATOR_URL := "https://sketchfab.com/3d-models/game-character-girl-rigged-textured-animated-e304748a4d704299bb1c37bb6f8cf40e"
const LICENSE_URL := "https://creativecommons.org/licenses/by/4.0/"

static func preview_requested() -> bool:
	return OS.has_feature("gbarzu_preview") or (
		OS.is_debug_build() and "--saina-gbarzu" in OS.get_cmdline_user_args())

static func scene() -> PackedScene:
	if preview_requested() and ResourceLoader.exists(PREVIEW_PATH, "PackedScene"):
		var candidate := load(PREVIEW_PATH) as PackedScene
		if candidate != null:
			return candidate
	return ORIGINAL
