extends RefCounted

## Stage numbers here are zero-based; the visible trip starts with the existing
## twenty-stage Fars campaign. Later provinces change every ten stages.
const FARS_OPENING_END := 20
const STAGES_PER_PROVINCE := 10

const FARS_NAMES := ["تخت جمشید", "پاسارگاد", "نقش رستم"]
const FARS_ART := ["persepolis.webp", "pasargadae.webp", "naqsh-e-rostam.webp"]
const PROVINCES := [
	{"province":"خوزستان", "place":"چغازنبیل", "art":"chogha-zanbil.webp", "ink":"#875039"},
	{"province":"کرمانشاه", "place":"طاق‌بستان", "art":"taq-e-bostan.webp", "ink":"#336c64"},
	{"province":"کرمان", "place":"ارگ بم", "art":"arg-e-bam.webp", "ink":"#a15e3a"},
	{"province":"آذربایجان غربی", "place":"تخت سلیمان", "art":"takht-e-soleyman.webp", "ink":"#475d80"},
]

static func for_stage(index: int) -> Dictionary:
	index = maxi(0, index)
	if index < FARS_OPENING_END:
		return _fars(0 if index < 7 else (1 if index < 14 else 2))
	@warning_ignore("integer_division")
	var block := (index - FARS_OPENING_END) / STAGES_PER_PROVINCE
	var region := block % (PROVINCES.size() + 1)
	if region < PROVINCES.size():
		return PROVINCES[region]
	@warning_ignore("integer_division")
	var visit := block / (PROVINCES.size() + 1)
	return _fars(visit % FARS_ART.size())

static func _fars(stop: int) -> Dictionary:
	return {"province":"فارس", "place":FARS_NAMES[stop], "art":FARS_ART[stop], "ink":"#754e7c"}

static func texture_path(index: int) -> String:
	return "res://assets/iran-heritage/" + str(for_stage(index).art)
