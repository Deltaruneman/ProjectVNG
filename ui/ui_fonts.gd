extends RefCounted
## Explicit bundled fallback: Web must not depend on fonts installed on the host OS.
const SYMBOLS := preload("res://assets/fonts/NotoSymbols/NotoSansSymbols2-Regular.ttf")
const SYMBOLS_TEXT := preload("res://assets/fonts/NotoSymbols/NotoSansSymbols.ttf")
const BODY := preload("res://assets/fonts/Noto/NotoSans.ttf")
const TITLE := preload("res://assets/fonts/Noto/NotoSerif.ttf")

static func install() -> void:
	for font: Font in [BODY, TITLE, ThemeDB.fallback_font]:
		if font == null:
			continue
		var chain := font.fallbacks.duplicate()
		for fallback: Font in [SYMBOLS, SYMBOLS_TEXT]:
			if not chain.has(fallback): chain.append(fallback)
		font.fallbacks = chain
