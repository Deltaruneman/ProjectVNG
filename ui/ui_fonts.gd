extends RefCounted
## One bundled text family for headings/body; explicit symbol fallbacks work on Web.
const SYMBOLS := preload("res://assets/fonts/NotoSymbols/NotoSansSymbols2-Regular.ttf")
const SYMBOLS_TEXT := preload("res://assets/fonts/NotoSymbols/NotoSansSymbols.ttf")
const BODY := preload("res://assets/fonts/BeVietnamPro/BeVietnamPro-Regular.ttf")
const TITLE := preload("res://assets/fonts/Cormorant/cormorant_title.tres")

static func install() -> void:
	ThemeDB.fallback_font = BODY
	var body: FontFile = BODY
	body.allow_system_fallback = false
	body.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	body.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	# Symbol faces have tall metrics; align them to the actual body baseline.
	for fallback: FontFile in [SYMBOLS, SYMBOLS_TEXT]:
		fallback.allow_system_fallback = false
		for size in range(1, 257):
			fallback.set_cache_ascent(0, size, body.get_ascent(size))
			fallback.set_cache_descent(0, size, body.get_descent(size))
	body.fallbacks = [SYMBOLS, SYMBOLS_TEXT]
	var title: FontVariation = TITLE
	title.fallbacks = [SYMBOLS, SYMBOLS_TEXT]
