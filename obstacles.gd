extends RefCounted

const BLOCKERS = ["crate", "jam", "lock"]
const TYPES = ["crate", "tile", "lock", "jam", "rug", "chocolate", "tray"]
const NAMES = {"crate":"جعبهٔ شیرینی", "tile":"کاشی شکسته", "lock":"قفل طلایی", "key":"کلید", "jam":"شیشهٔ مربا", "rug":"فرش خاک‌گرفته", "chocolate":"شکلات یخ‌زده", "tray":"سینی پذیرایی"}
const HELP = {
	"crate":"کنار جعبه چند بار مهره جور کن.",
	"tile":"مهره‌های روی کاشی را جور کن.",
	"lock":"مهرهٔ روی کلید را حذف کن تا قفل باز شود.",
	"jam":"کنار شیشهٔ مربا مهره جور کن.",
	"rug":"روی فرش چند بار مهره جور کن.",
	"chocolate":"لایه‌های روی شکلات را با جور کردن بشکن.",
	"tray":"مهره‌های زیر سینی را حذف کن تا به پایین برسد."
}

static func initial(level: Dictionary) -> Dictionary:
	var result := {}
	var config: Dictionary = level.get("obstacle", {})
	var kind: String = config.get("kind", "")
	if not TYPES.has(kind):
		return result
	for cell in config.get("cells", []):
		result[int(cell)] = {"kind":kind, "hp":clampi(int(config.get("hp", 1)), 1, 3)}
	if kind == "lock":
		for cell in config.get("keys", []):
			result[int(cell)] = {"kind":"key", "hp":1}
	return result

static func art(kind: String) -> String:
	return "obstacle-" + kind + ".svg"
