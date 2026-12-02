extends GutTest
## T2258: every glyph on the key cards (settings panel, first-launch card, the rooms' cards) is in the font that draws
## it; the arrow caps draw their arrows as shapes, one per arrow.

func test_the_settings_panel_draws_every_glyph_and_its_four_arrows() -> void:
	var p := SettingsPanel.new()
	add_child_autofree(p)
	_assert_glyphs(p)
	assert_eq(_arrows(p), 4, "↑ ↓ ← → drawn as shapes")

func test_the_first_launch_card_draws_every_glyph_and_its_two_arrows() -> void:
	var card := BrightnessCard.new(Settings.new())
	add_child_autofree(card)
	_assert_glyphs(card)
	assert_eq(_arrows(card), 2, "← → drawn as shapes")

func test_every_room_s_card_draws_every_glyph() -> void:
	for r in Hub.rooms():
		for pad in [false, true]:
			var c := Hub.card(r, pad)
			add_child_autofree(c)
			_assert_glyphs(c)

## Fails on each character of a label or button its font has no glyph for.
func _assert_glyphs(n: Node) -> void:
	for c in n.find_children("*", "Control", true, false):
		if c is Label or c is Button:
			var font: Font = c.get_theme_font("font")
			for ch in c.text:
				assert_true(font.has_char(ch.unicode_at(0)), "'%s' in %s's font (%s)" % [ch, c.text, font.get_font_name()])

static func _arrows(n: Node) -> int:
	return n.find_children("*", "Control", true, false).filter(func(c: Control) -> bool: return c is Hub.Arrow).size()
