class_name LogBookcase
extends Container

## The shelf, laid out like TapeDeck's library: books stand on planks in rows that wrap to the
## next shelf, with empty shelves down to the bottom so it reads as a bookcase. Children are
## placed in order (spines, then the dashed + slot).

const ROW_H := 192.0
const BOOK_H := 160.0
const PLANK := 12.0
const GAP := 8.0
const PAD := 10.0

var view_h := 0.0
var plank_ys: Array = []
var plank_labels := {}      # plank index -> label drawn on it ("PROGRAMS")


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_layout()


func _layout() -> void:
	var x := PAD
	var y := PAD
	plank_ys.clear()
	plank_labels.clear()
	for c in get_children():
		var ch := c as Control
		if ch == null or not ch.visible or ch.is_queued_for_deletion():
			continue
		var w := ch.custom_minimum_size.x
		var h := minf(ch.custom_minimum_size.y, BOOK_H)
		# a child with "shelf_label" starts its own shelf, labelled on the plank under it
		if ch.has_meta("shelf_label"):
			if x > PAD:
				plank_ys.append(y + BOOK_H)
				x = PAD
				y += ROW_H
			plank_labels[plank_ys.size()] = str(ch.get_meta("shelf_label"))
		if x + w > size.x - PAD and x > PAD:
			plank_ys.append(y + BOOK_H)
			x = PAD
			y += ROW_H
		fit_child_in_rect(ch, Rect2(x, y + BOOK_H - h, w, h))
		x += w + GAP
	plank_ys.append(y + BOOK_H)
	var py := y + BOOK_H + ROW_H
	while py + PLANK < view_h:
		plank_ys.append(py)
		py += ROW_H
	var want := y + BOOK_H + PLANK + PAD + (24.0 if not plank_labels.is_empty() else 0.0)
	if absf(custom_minimum_size.y - want) > 0.5:
		custom_minimum_size.y = want
	queue_redraw()


func _draw() -> void:
	LogUI.init_fonts()
	for i in plank_ys.size():
		var py: float = plank_ys[i]
		draw_rect(Rect2(0, py, size.x, PLANK), LogUI.INK)
		draw_rect(Rect2(2, py + 2, size.x - 4, PLANK - 4), LogUI.WOOD)
		draw_rect(Rect2(2, py + 2, size.x - 4, 2), LogUI.WOOD_HI)
		if plank_labels.has(i):
			# a brass label plate on the plank
			var t := str(plank_labels[i])
			var tw := LogUI.pixel_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			var plate := Rect2(PAD, py + PLANK + 4, tw + 16, 16)
			draw_rect(plate, LogUI.INK)
			draw_rect(plate.grow(-2), LogUI.GOLD)
			draw_string(LogUI.pixel_font, Vector2(plate.position.x + 8, plate.position.y + 12), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, LogUI.INK)


## The dashed outline after the last program: click it for a new program (TapeDeck has the same).
class AddSlot extends Button:
	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		custom_minimum_size = Vector2(LogSpine.WIDTH, LogBookcase.BOOK_H - 8.0)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		LogUI.init_fonts()
		var hot := is_hovered()
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(LogUI.INK, 0.25 if hot else 0.12))
		var col := LogUI.GOLD_LIGHT if hot else Color(LogUI.ON_WOOD, 0.6)
		var i := 0.0
		while i < r.size.x:
			draw_rect(Rect2(i, 0, minf(4, r.size.x - i), 2), col)
			draw_rect(Rect2(i, r.size.y - 2, minf(4, r.size.x - i), 2), col)
			i += 8
		i = 0.0
		while i < r.size.y:
			draw_rect(Rect2(0, i, 2, minf(4, r.size.y - i)), col)
			draw_rect(Rect2(r.size.x - 2, i, 2, minf(4, r.size.y - i)), col)
			i += 8
		var font := LogUI.pixel_font
		var pw := font.get_string_size("+", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_string(font, Vector2((r.size.x - pw) / 2.0, r.size.y / 2.0 + 8), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)
