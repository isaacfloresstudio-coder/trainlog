class_name PocketDesignTokens
extends RefCounted

# Shared PocketLog palette. Feature screens may add semantic accents, but their
# surfaces, ink, focus, and spacing should begin here.
const INK := Color("49382f")
const INK_MUTED := Color("755445")
const PAPER := Color("ead9ad")
const PAPER_LIGHT := Color("f0dfb5")
const WOOD := Color("68452f")
const WOOD_DARK := Color("38272a")
const GOLD := Color("d2a35e")
const GOLD_LIGHT := Color("f4d58a")
const LEAF := Color("637947")
const FOCUS := Color("ffe18a")
const OVERLAY := Color(0.03, 0.025, 0.03, 0.86)
const SUCCESS := Color("9ee3b1")
## Selected / toggled-on state for every toggle button, chip and tab: gold
## fill + ink text. (It was dark wood in the base theme while the catalog and
## Training Analysis drew gold, so "selected" looked different per screen.)
const SELECTED_FILL := GOLD_LIGHT
const SELECTED_BORDER := Color("c8954d")
## Room HUD boxes (title, status, MENU, chat): night-blue fill, gold border.
const HUD_FILL := Color("25283a")
## Text roles on parchment: INK_HEADING (titles), INK (body), INK_MUTED
## (secondary / captions). Every dark text colour on paper is one of these.
const INK_HEADING := Color("573527")
## Text on wood buttons / dark surfaces.
const TEXT_ON_WOOD := Color("f7e5ae")
const TEXT_ON_WOOD_HOVER := Color("fff0bd")
const GOLD_PALE := Color("f1d79d")
const GOLD_HOVER := Color("e0b35f")
const WOOD_HOVER := Color("805637")
## Inset cards on parchment pages.
const PAPER_CARD := Color("ead7a5")
const BORDER_CARD := Color("c49a58")
## Text inputs.
const FIELD_BORDER := Color("b9864d")
const FIELD_FOCUS := Color("fff0c5")
const FIELD_FOCUS_BORDER := Color("d29b48")
const HUD_HOVER := Color("33374d")
const ERROR := Color("ff9b8f")

const SPACE_XS := 4
const SPACE_SM := 8
const SPACE_MD := 12
const SPACE_LG := 18
const SPACE_XL := 26

const TYPE_CAPTION := 8
const TYPE_BODY := 10
const TYPE_CONTROL := 12
const TYPE_HEADING := 18
const TYPE_TITLE := 24
## Every font_size override in UI code is one of these (see
## visual_consistency_smoke_test). Odd 13-25 sizes were snapped DOWN a step.
const TYPE_SCALE := [7, 8, 9, 10, 11, 12, 14, 16, 18, 20, 22, 24]


static func contrast_color(normal: Color, high_contrast: bool, dark_surface := false) -> Color:
	if not high_contrast:
		return normal
	return Color.WHITE if dark_surface else Color("241b17")


static func surface(fill: Color = PAPER, border: Color = GOLD) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box

static func selected_surface(border: Color = SELECTED_BORDER) -> StyleBoxFlat:
	return surface(SELECTED_FILL, border)


## Applies the shared selected-state look to one theme's button type.
static func apply_selected_state(theme: Theme, type: String, padding: int = -1) -> void:
	var selected := selected_surface()
	var selected_hover := selected_surface(FOCUS)
	if padding >= 0:
		for box in [selected, selected_hover]:
			box.content_margin_left = padding
			box.content_margin_right = padding
			box.content_margin_top = padding
			box.content_margin_bottom = padding
	theme.set_stylebox("pressed", type, selected)
	theme.set_stylebox("hover_pressed", type, selected_hover)
	theme.set_color("font_pressed_color", type, INK)
	theme.set_color("font_hover_pressed_color", type, INK)
	theme.set_color("icon_pressed_color", type, INK)
	theme.set_color("icon_hover_pressed_color", type, INK)


static func hud_surface(padding: int = 8, border: Color = GOLD) -> StyleBoxFlat:
	var box := surface(HUD_FILL, border)
	box.set_border_width_all(3)
	box.content_margin_left = padding
	box.content_margin_right = padding
	box.content_margin_top = padding
	box.content_margin_bottom = padding
	return box


static func interface_theme(font: Font, font_size: int = 16) -> Theme:
	var result := Theme.new()
	result.default_font = font
	result.default_font_size = font_size
	result.set_stylebox("panel", "PanelContainer", surface())
	result.set_stylebox("panel", "Window", surface())
	result.set_stylebox("panel", "AcceptDialog", surface())
	result.set_stylebox("panel", "PopupMenu", surface())
	for type in ["Label", "CheckButton", "CheckBox", "LineEdit", "TextEdit", "OptionButton", "PopupMenu"]:
		result.set_color("font_color", type, INK)
	for type in ["Button", "MenuButton", "OptionButton"]:
		result.set_stylebox("normal", type, surface(WOOD, GOLD))
		result.set_stylebox("hover", type, surface(WOOD_HOVER, GOLD_LIGHT))
		result.set_stylebox("focus", type, surface(WOOD, FOCUS))
		result.set_stylebox("disabled", type, surface(Color("c8bb98"), Color("a99a78")))
		result.set_color("font_color", type, GOLD_LIGHT)
		result.set_color("font_focus_color", type, GOLD_LIGHT)
		result.set_color("font_hover_color", type, Color.WHITE)
		result.set_color("font_disabled_color", type, Color("625844"))
		apply_selected_state(result, type)
	for type in ["CheckButton", "CheckBox"]:
		result.set_stylebox("normal", type, surface(PAPER_LIGHT, GOLD))
		result.set_stylebox("hover", type, surface(PAPER_LIGHT, FOCUS))
		result.set_stylebox("pressed", type, surface(PAPER, GOLD))
		result.set_stylebox("focus", type, surface(PAPER_LIGHT, FOCUS))
		result.set_color("font_color", type, INK)
		result.set_color("font_focus_color", type, INK)
		result.set_color("font_pressed_color", type, INK)
		result.set_color("font_hover_color", type, INK)
	for type in ["LineEdit", "TextEdit"]:
		result.set_stylebox("normal", type, surface(PAPER_LIGHT, FIELD_BORDER))
		result.set_stylebox("focus", type, surface(FIELD_FOCUS, GOLD))
		result.set_color("font_placeholder_color", type, INK_MUTED)
	result.set_constant("buttons_min_height", "AcceptDialog", 52)
	result.set_constant("buttons_min_width", "AcceptDialog", 170)
	# Native Window/AcceptDialog titlebars are drawn separately from the
	# "panel" stylebox above (that only covers the content area) -- without
	# these, every dialog shows Godot's default gray engine titlebar on top
	# of an otherwise fully themed parchment body. These keys retheme every
	# dialog across the whole game from this one shared place.
	# Godot draws embedded_border only UNDER the content area; the expand
	# margins are what extend it behind the title bar. Without them every
	# dialog title (and its close X) floated over the room art.
	var title_height := 36
	var frame := surface(WOOD_DARK, GOLD)
	frame.expand_margin_top = title_height + 2
	frame.expand_margin_left = 3
	frame.expand_margin_right = 3
	frame.expand_margin_bottom = 3
	result.set_stylebox("embedded_border", "Window", frame)
	result.set_stylebox("embedded_unfocused_border", "Window", frame)
	result.set_color("title_color", "Window", GOLD_LIGHT)
	result.set_font("title_font", "Window", font)
	result.set_font_size("title_font_size", "Window", TYPE_HEADING)
	result.set_constant("title_height", "Window", title_height)
	result.set_constant("close_h_offset", "Window", 22)
	result.set_constant("close_v_offset", "Window", 24)
	return result
