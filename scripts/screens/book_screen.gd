class_name LogBookScreen
extends RefCounted

## BOOK: the page list (tracklist). Click a row to open it; drag a row to reorder.


static func build(app: LogApp, root: VBoxContainer) -> void:
	var book := app.current_book()
	if str(book.kind) == "journal":
		LogJournal.build(app, root)
		return
	if str(book.kind) == "progress":
		LogProgressScreen.build(app, root)
		return
	var settings := LogUI.button("BOOK SETTINGS", "dark")
	settings.pressed.connect(func(): app.book_dialog(book))
	var new_page := LogUI.button("+ PAGE", "gold", "Ctrl+N")
	new_page.pressed.connect(app.new_page)
	root.add_child(app.top_bar([["SHELF", app.show_shelf], [str(book.title).to_upper()]], [settings, new_page]))

	var p := LogUI.panel(LogUI.PAPER, 0)
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var m := 16 if not AppPhone.is_phone() else 8
	root.add_child(LogUI.margin(p, m, m, m, m))
	p.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	var col := LogUI.vbox(0)
	p.add_child(col)

	var head := LogUI.hbox(14)
	var sw := Panel.new()
	sw.custom_minimum_size = Vector2(28, 28)
	sw.add_theme_stylebox_override("panel", LogUI.box(LogUI.book_colour(int(book.colour)), LogUI.INK, 2))
	head.add_child(sw)
	var title := LogUI.px(str(book.title).to_upper(), 16)
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.custom_minimum_size.x = 60
	if AppPhone.is_phone():
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var kind := LogUI.px(str(book.kind).to_upper(), 8, LogUI.INK)
	kind.add_theme_stylebox_override("normal", LogUI.pad_box(LogUI.PAPER_HI, LogUI.INK, 5, 4))
	head.add_child(kind)
	var note := LogUI.label(str(book.note) if not str(book.note).is_empty() else "Drag pages to reorder.", 14, LogUI.MUTED)
	note.clip_text = true
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(note)
	note.visible = not AppPhone.is_phone()   # phone: no room beside the title
	head.add_child(LogUI.label("%d page%s" % [book.pages.size(), "" if book.pages.size() == 1 else "s"], 14, LogUI.MUTED))
	col.add_child(LogUI.margin(head, 20 if not AppPhone.is_phone() else 12, 16, 20 if not AppPhone.is_phone() else 12, 14))
	var rule := ColorRect.new()
	rule.color = LogUI.BORDER
	rule.custom_minimum_size.y = 2
	col.add_child(rule)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var list := LogUI.vbox(0)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(LogUI.margin(list, 12, 6, 12, 12))
	list.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if book.pages.is_empty():
		list.add_child(LogUI.margin(LogUI.label("No pages yet - Ctrl+N or + PAGE starts one.", 16, LogUI.MUTED), 10, 20, 10, 0))
	for i in book.pages.size():
		list.add_child(_row(app, book, i))


static func _row(app: LogApp, book: Dictionary, i: int) -> Control:
	var entry: Dictionary = book.pages[i]
	var sum := app.store.page_summary(book, entry)
	var b := Button.new()
	b.name = "Page_" + str(sum.title)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size.y = 62
	var line := LogUI.box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0)
	line.border_width_bottom = 1
	line.border_color = Color(LogUI.BORDER, 0.45)
	b.add_theme_stylebox_override("normal", line)
	var hover := line.duplicate()
	hover.bg_color = Color(LogUI.PAPER_HI, 0.7)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	var row := LogUI.hbox(14)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 10
	row.offset_right = -10
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var no := LogUI.px("%02d" % (i + 1), 8, LogUI.MUTED)
	no.custom_minimum_size.x = 28
	row.add_child(no)
	var texts := LogUI.vbox(2)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	var t := LogUI.label(str(sum.title), 17, LogUI.HEADING)
	t.clip_text = true
	texts.add_child(t)
	var first := LogUI.label(str(sum.first) if not str(sum.first).is_empty() else "empty", 14, LogUI.MUTED)
	first.clip_text = true
	texts.add_child(first)
	row.add_child(texts)
	var chip := LogUI.chip(str(sum.status))
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(chip)
	var wc := LogUI.label("%d words" % sum.words, 14, LogUI.MUTED)
	wc.custom_minimum_size.x = 80
	wc.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(wc)
	var dt := LogUI.label(LogUI.when(str(sum.updated)), 14, LogUI.MUTED)
	dt.custom_minimum_size.x = 110
	dt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(dt)
	if AppPhone.is_phone():
		# phone: words and date go under the title instead of in columns
		wc.visible = false
		dt.visible = false
		first.text = "%d words  ·  %s" % [sum.words, dt.text]
	for c in row.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for cc in c.get_children():
			cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var page_id: String = entry.id
	b.pressed.connect(func(): app.open_page(book.id, page_id))
	# Drag to reorder: drop on a row = take its place.
	b.set_drag_forwarding(
		func(_pos):
			var preview := LogUI.label(str(sum.title), 17, LogUI.INK)
			preview.add_theme_stylebox_override("normal", LogUI.pad_box(LogUI.GOLD_LIGHT, LogUI.INK, 10, 6))
			b.set_drag_preview(preview)
			return {"ink_page": page_id},
		func(_pos, data): return data is Dictionary and data.has("ink_page") and data.ink_page != page_id,
		func(_pos, data):
			app.store.move_page(book, str(data.ink_page), i)
			app.open_book(book.id))
	return b
