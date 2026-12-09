extends SceneTree
func _initialize() -> void:
    var fonts := preload("res://ui/ui_fonts.gd")
    fonts.install()
    for glyph in "⋮⌖↺−+Một sức mạnh kì lạ khiến bạn không thể bước qua":
        var found := false
        for font: Font in [fonts.BODY, fonts.SYMBOLS, fonts.SYMBOLS_TEXT]:
            found = found or font.has_char(glyph.unicode_at(0))
        if not found: print("MISSING_BUNDLED_GLYPH ", glyph, " U+", String.num_uint64(glyph.unicode_at(0), 16))
    print("BUNDLED_FONT_AUDIT_COMPLETE")
    quit()
