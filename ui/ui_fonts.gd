extends RefCounted
## Explicit bundled fallback: Web must not depend on fonts installed on the host OS.
const SYMBOLS := preload("res://assets/fonts/NotoSymbols/NotoSansSymbols2-Regular.ttf")
const SYMBOLS_TEXT := preload("res://assets/fonts/NotoSymbols/NotoSansSymbols.ttf")
const BODY := preload("res://assets/fonts/Noto/NotoSans.ttf")
const TITLE := preload("res://assets/fonts/VT323/VT323-Regular.ttf")

static func install() -> void:
	ThemeDB.fallback_font = BODY
	var pixel: FontFile = TITLE
	pixel.allow_system_fallback = false
	pixel.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	pixel.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	pixel.oversampling = 1.0
	# Symbol fonts include unusually tall line metrics. Match the pixel baseline
	# so a fallback cannot double every label's height, even in plain Latin text.
	for fallback: FontFile in [SYMBOLS, SYMBOLS_TEXT]:
		for size in range(1, 257):
			fallback.set_cache_ascent(0, size, float(size) * 0.8)
			fallback.set_cache_descent(0, size, float(size) * 0.2)
	pixel.fallbacks = [SYMBOLS, SYMBOLS_TEXT]
	var body: FontFile = BODY
	body.allow_system_fallback = false
	body.fallbacks = [SYMBOLS, SYMBOLS_TEXT]
