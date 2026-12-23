class_name LogSidebar
extends RefCounted

## The left sidebar on book and page screens: every book, and the open book's pages folded out
## under it - click any of them to go straight there without going back to the shelf. Training's
## days are not repeated here: they're listed once, beside its calendar.
## Ctrl+\ shows/hides it; it steps aside on narrow windows and in focus mode.

const WIDTH := 250.0
const MIN_WINDOW := 900.0   # logical window width below which the sidebar hides itself
const BG := Color("2f2124")
const MUTED_ON_DARK := Color("b99b7c")


static func build(app: LogApp) -> Control:
	var panel := PanelContainer.new()
	panel.name = "Sidebar"
	panel.custom_minimum_size.x = WIDTH
	var ps := LogUI.box(BG, LogUI.INK, 0)
	ps.border_width_right = 2
	panel.add_theme_stylebox_override("panel", ps)
	var col := LogUI.vbox(0)
	panel.add_child(col)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var list := LogUI.vbox(2)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(LogUI.margin(list, 10, 12, 10, 12))
	list.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var current_page := str(app.page.get("id", "")) if app.screen == "page" else ""
	var head := LogUI.px("BOOKS", 8, MUTED_ON_DARK)
	list.add_child(LogUI.margin(head, 8, 12, 8, 4))
	for b in app.store.books:
		var open: bool = b.id == app.book_id
		var row := _book_row(b, open, true)
		row.name = "Side_" + str(b.title)
		var id: String = b.id
		row.pressed.connect(func(): app.open_book(id))
		list.add_child(row)
		if open and str(b.kind) != "journal":
			var entries: Array = b.pages.duplicate()
			var journal := false
			for e in entries:
				list.add_child(_page_row(app, b, e, e.id == current_page, journal))
			if entries.is_empty():
				list.add_child(LogUI.margin(LogUI.label("no pages yet", 14, MUTED_ON_DARK), 38, 2, 8, 4))

	var foot := LogUI.hbox(6)
	var book := app.current_book()
	var add_page := _foot_button(LogApp.add_label(book), {"journal": "Today's workout", "routines": "A new routine in this program"}.get(str(book.get("kind", "")), "New page in this book") + " (Ctrl+N)")
	add_page.name = "SideNewPage"
	add_page.pressed.connect(app.new_page)
	add_page.visible = str(book.get("kind", "")) != "progress"   # (Progress writes its own pages)
	foot.add_child(add_page)
	var add_book := _foot_button("+ PROGRAM", "New program - a book of routines to follow")
	add_book.name = "SideNewProgram"
	add_book.pressed.connect(func(): app.book_dialog({}))
	foot.add_child(add_book)
	var fs := PanelContainer.new()
	var fst := LogUI.box(Color(0, 0, 0, 0.15), Color(0, 0, 0, 0), 0)
	fst.border_width_top = 2
	fst.border_color = Color(0, 0, 0, 0.4)
	fst.content_margin_left = 10
	fst.content_margin_right = 10
	fst.content_margin_top = 8
	fst.content_margin_bottom = 8
	fs.add_theme_stylebox_override("panel", fst)
	fs.add_child(foot)
	col.add_child(fs)
	return panel


static func _row_style(b: Button, current: bool, indent: int) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var normal := LogUI.pad_box(LogUI.GOLD if current else Color(0, 0, 0, 0), LogUI.INK if current else Color(0, 0, 0, 0), 8, 5)
	normal.content_margin_left = indent
	var hover := LogUI.pad_box(LogUI.GOLD_LIGHT if current else Color(1, 1, 1, 0.07), LogUI.INK if current else Color(0, 0, 0, 0), 8, 5)
	hover.content_margin_left = indent
	for st in ["normal", "focus"]:
		b.add_theme_stylebox_override(st, normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	var fg := LogUI.INK if current else LogUI.ON_WOOD
	for k in ["font_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(k, fg)
	b.add_theme_color_override("font_hover_color", LogUI.INK if current else LogUI.GOLD_LIGHT)


static func _dot(b: Button, colour: Color, x: float, size: float, striped := false) -> void:
	var d := Panel.new()
	var st := LogUI.box(colour, LogUI.INK, 2)
	d.add_theme_stylebox_override("panel", st)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	d.offset_left = x
	d.offset_right = x + size
	d.offset_top = -size / 2.0
	d.offset_bottom = size / 2.0
	if striped:
		d.tooltip_text = ""
		st.bg_color = Color("e9d7aa")
	b.add_child(d)


static func _book_row(book: Dictionary, open: bool, show_count: bool) -> Button:
	var b := Button.new()
	b.text = str(book.title)
	b.add_theme_font_size_override("font_size", 15)
	_row_style(b, false, 34)
	if open:
		b.add_theme_color_override("font_color", LogUI.GOLD_LIGHT)
	_dot(b, LogUI.book_colour(int(book.get("colour", 0))), 10, 14, book.id == LogStore.SCRAPS_ID)
	if show_count:
		var n := Label.new()
		n.text = str(book.pages.size())
		n.add_theme_font_override("font", LogUI.pixel_font)
		n.add_theme_font_size_override("font_size", 8)
		n.add_theme_color_override("font_color", MUTED_ON_DARK)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		n.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		n.offset_left = -30
		n.offset_right = -8
		n.offset_top = -5
		n.offset_bottom = 5
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.add_child(n)
		var st: StyleBoxFlat = b.get_theme_stylebox("normal")
		st.content_margin_right = 34
	return b


static func _page_row(app: LogApp, book: Dictionary, entry: Dictionary, current: bool, journal: bool) -> Button:
	var sum := app.store.page_summary(book, entry)
	var b := Button.new()
	var title := str(sum.title)
	b.text = (LogJournal.short_date(title) if journal else title) + (("  ·  %s's" % str(sum.conflict)) if not str(sum.conflict).is_empty() else "")
	b.name = "SidePage_" + title
	b.tooltip_text = title
	b.add_theme_font_size_override("font_size", 14)
	_row_style(b, current, 50)
	var id: String = entry.id
	var bid: String = book.id
	b.pressed.connect(func(): app.open_page(bid, id))
	return b


static func _foot_button(text: String, tip: String) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_override("font", LogUI.pixel_font)
	b.add_theme_font_size_override("font_size", 8)
	b.add_theme_color_override("font_color", MUTED_ON_DARK)
	b.add_theme_color_override("font_hover_color", LogUI.GOLD_LIGHT)
	return b
