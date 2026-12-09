extends SceneTree

func _initialize() -> void:
	preload("res://ui/ui_fonts.gd").install()
	var symbols := "✦×↩➤✧✹☄❄⚡⋮◈−↺⚠▶✓→⌖⇣⇧❖✶✚✷◇↑↓←ⅢⅤ♡☆"
	var report: Dictionary = {}
	for family: String in ["NotoSans", "NotoSerif"]:
		var font := load("res://assets/fonts/Noto/" + family + ".ttf") as Font
		var supported := font.get_supported_chars()
		var covered := ""
		var missing := ""
		for symbol: String in symbols:
			if supported.contains(symbol): covered += symbol
			else: missing += symbol
		report[family] = {"covered": covered, "missing": missing}
	print("UI_FONT_COVERAGE ", JSON.stringify(report))
	quit()
