extends RefCounted

const BLOCKERS = ["crate", "jam", "lock"]
const TYPES = ["crate", "tile", "lock", "jam", "rug", "chocolate", "tray", "honey"]
const NAMES = {"crate":"جعبهٔ چوبی", "tile":"کاشی شکسته", "lock":"قفل طلایی", "key":"کلید", "jam":"شیشهٔ مربا", "rug":"فرش خاک‌گرفته", "chocolate":"شکلات یخ‌زده", "tray":"سینی پذیرایی", "honey":"عسل"}
const HELP = {
	"crate":"کنار جعبه مهره جور کن: ضربهٔ اول می‌شکنه، ضربهٔ دوم خردش می‌کنه.",
	"tile":"مهره‌های روی کاشی را جور کن.",
	"lock":"مهرهٔ روی کلید را حذف کن تا قفل باز شود.",
	"jam":"کنار شیشهٔ مربا مهره جور کن.",
	"rug":"روی فرش چند بار مهره جور کن.",
	"chocolate":"لایه‌های روی شکلات را با جور کردن بشکن.",
	"tray":"مهره‌های زیر سینی را حذف کن تا به پایین برسد.",
	"honey":"مهرهٔ روی عسل رو جور کن یا با قدرتی بزن. اگه عسل نزنی، ممکنه به یه خونهٔ کناری پخش شه."
}

static func initial(level: Dictionary) -> Dictionary:
	var result := {}
	var config: Dictionary = level.get("obstacle", {})
	var kind: String = config.get("kind", "")
	if TYPES.has(kind):
		for cell in config.get("cells", []):
			var hp := 2 if kind == "crate" else (1 if kind == "honey" else clampi(int(config.get("hp", 1)), 1, 3))
			result[int(cell)] = {"kind":kind, "hp":hp}
		if kind == "lock":
			for cell in config.get("keys", []):
				result[int(cell)] = {"kind":"key", "hp":1}
	# Legacy pink blockers are wooden crates too; respect authored overlaps.
	var holes: Array[int] = []
	for hole in level.get("holes", []):
		holes.append(int(hole))
	if kind == "honey":
		for hole in holes:
			result.erase(hole)
	for cell in level.get("bricks", []):
		var index := int(cell)
		if kind == "honey":
			result.erase(index)
		if not holes.has(index) and not result.has(index):
			result[index] = {"kind":"crate", "hp":2}
	return result

static func art(kind: String, hp: int = 2) -> String:
	if kind == "crate" and hp == 1:
		return "obstacle-crate-cracked.svg"
	return "obstacle-" + kind + ".svg"
