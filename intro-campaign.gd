extends RefCounted

const WideGrid = preload("res://wide-grid.gd")
const EndlessStages = preload("res://endless-stages.gd")
const REVISION := 1
const INTRO_COUNT := 20
const CHAPTER_NAMES := ["تخت جمشید", "پاسارگاد", "نقش رستم"]

static func assemble(old_levels: Array, redesigned: Array) -> Array:
	var result := []
	for i in old_levels.size():
		if i >= INTRO_COUNT or redesigned.size() != INTRO_COUNT:
			var legacy := WideGrid.expand_level(old_levels[i])
			result.append(EndlessStages.with_intro_variation(legacy, i) if i < INTRO_COUNT else legacy)
			continue
		var stage: Dictionary = redesigned[i].duplicate(true)
		stage.layout_revision = REVISION
		stage.heritage_chapter = 0 if i < 7 else (1 if i < 14 else 2)
		result.append(EndlessStages.with_intro_variation(stage, i))
	return result

static func backdrop(stage: Dictionary, stage_index: int) -> int:
	return int(stage.get("heritage_chapter", posmod(stage_index, CHAPTER_NAMES.size())))

static func chapter_title(stage: Dictionary) -> String:
	var chapter := int(stage.get("heritage_chapter", -1))
	return CHAPTER_NAMES[chapter] if chapter >= 0 and chapter < CHAPTER_NAMES.size() else ""
