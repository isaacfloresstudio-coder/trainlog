class_name LogShelfScreen
extends RefCounted

## SHELF, laid out like TapeDeck's library so the apps feel the same: the bookcase (Training and
## Notes on the top shelf; the PROGRAMS shelf below with every program book and a dashed + for a
## new one), a paper card for the selected book (OPEN / TODAY or + ROUTINE or + PAGE / EDIT, and
## DELETE for programs) and the library bar at the bottom. IMPORT and SEND sit in the top bar.
## Click a book = select it; double-click, Enter or OPEN = open it where you left off.
## Keys: arrows pick a book, 1-9 open that page, F2 edit book, Delete deletes a program.


static func build(app: LogApp, root: VBoxContainer) -> void:
	var phone := AppPhone.is_phone()
	var imp := LogUI.button("IMPORT", "dark")
	imp.name = "ShelfImport"
	imp.tooltip_text = "Bring in a .logbook file (a book someone SENT you, or one from your other device)"
	imp.pressed.connect(app.import_pack_dialog)
	var send := LogUI.button("SEND", "dark")
	send.name = "ShelfSend"
	send.tooltip_text = "Pack the selected book into one .logbook file in Documents/TrainLog Exports (opens the folder)"
	send.pressed.connect(func():
		if phone or app.shelf_card == null or not is_instance_valid(app.shelf_card) or not app.shelf_card.visible:
			app.send_dialog()   # (no card showing which book is selected)
		else:
			app.send_book(app.store.find_book(app.shelf_selection())))
	var settings := LogUI.button("SETTINGS", "dark")
	settings.name = "ShelfSettings"
	settings.tooltip_text = "Writing font, text size, display size, units, rest timer (Ctrl+,)"
	settings.pressed.connect(app.settings_dialog)
	var buttons: Array = [imp, send, settings]
	if phone:   # SYNC with the PC (pairs first if needed); kept out of MORE like TODAY
		var sy := LogUI.button("SYNC", "dark")
		sy.name = "ShelfSync"
		sy.set_meta("keep_visible", true)
		sy.pressed.connect(func(): app.sync.sync_tap())
		buttons.append(sy)
	if phone:   # (no card on a phone: today's workout is one tap from the shelf)
		var today := LogUI.button("TODAY", "gold")
		today.name = "ShelfToday"
		today.set_meta("keep_visible", true)   # (never moves into MORE)
		today.pressed.connect(app.open_today)
		buttons.append(today)
	root.add_child(app.top_bar([["SHELF"]], buttons))

	var main := LogUI.hbox(10)
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(LogUI.margin(main, 10, 10, 10, 10))
	main.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main.add_child(scroll)
	var case := LogBookcase.new()
	case.name = "Bookcase"
	case.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(case)
	scroll.resized.connect(func():
		case.view_h = scroll.size.y
		case.queue_sort())

	var sel := app.shelf_selection()
	var first_program := true
	for b in app.store.books:
		var spine := LogSpine.new(b, b.id == sel)
		if str(b.kind) == "routines" and first_program:
			spine.set_meta("shelf_label", "PROGRAMS")
			first_program = false
		spine.name = "Spine_" + str(b.title)
		var id: String = b.id
		spine.pressed.connect(func(): app.shelf_select(id))
		spine.open_requested.connect(func(): app.shelf_open(id))
		spine.menu_requested.connect(func():   # right-click, or a long press on a phone
			if app.shelf_card != null and is_instance_valid(app.shelf_card) and app.shelf_card.visible:
				app.shelf_select(id)
			else:
				app.shelf_book = id   # (no card: select without opening the book)
			_book_menu(app, spine, id))
		case.add_child(spine)
	var add := LogBookcase.AddSlot.new()
	add.name = "AddBook"
	add.tooltip_text = "New program - a book of routines to follow (e.g. Upper/Lower split)"
	add.pressed.connect(func(): app.book_dialog({}))
	if first_program:
		add.set_meta("shelf_label", "PROGRAMS")
	case.add_child(add)

	var card := LogUI.vbox(0)
	card.name = "ShelfCard"
	main.add_child(card)
	app.shelf_card = card
	fill_card(app)
	# Same width rule as TapeDeck's card; a narrow window gives the books the room (a click
	# then opens the book straight away).
	LogUI.on_width(main, func(w: float):
		card.custom_minimum_size.x = clampf(w * 0.4, 340.0, 470.0)
		card.visible = w >= 700.0)

	root.add_child(_footer(app))


## The selected book's card: colour strip, title, what it is, its pages, and the actions.
static func fill_card(app: LogApp) -> void:
	var holder: VBoxContainer = app.shelf_card
	if holder == null or not is_instance_valid(holder):
		return
	for c in holder.get_children():
		holder.remove_child(c)
		c.queue_free()
	var book := app.store.find_book(app.shelf_selection())
	if book.is_empty():
		return
	var scratch: bool = book.id == LogStore.SCRAPS_ID
	var journal := str(book.kind) == "journal"
	var panel := PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", LogUI.box(LogUI.PAPER, LogUI.INK, 2, 0, 4))
	holder.add_child(panel)
	var col := LogUI.vbox(0)
	panel.add_child(col)
	var strip := ColorRect.new()
	strip.color = LogUI.BORDER if scratch else LogUI.book_colour(int(book.colour))
	strip.custom_minimum_size.y = 6
	col.add_child(strip)
	var inner := LogUI.vbox(10)
	inner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(LogUI.margin(inner, 12, 12, 12, 12))
	inner.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL

	var title := LogUI.px(str(book.title).to_upper(), 16)
	title.name = "CardTitle"
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	inner.add_child(title)

	var summaries: Array = []
	var newest := ""
	var words := 0
	for e in book.pages:
		var sum := app.store.page_summary(book, e)
		summaries.append(sum)
		words += int(sum.words)
		if str(sum.updated) > newest:
			newest = str(sum.updated)
	var meta := LogUI.hbox(8)
	var note := str(book.get("note", ""))
	var sub_text := note if not note.is_empty() else ("%d words" % words) + ("  -  edited " + LogUI.when(newest) if not newest.is_empty() else "")
	var days := app.index.day_summaries(book) if journal else {}
	if journal:
		var done := days.values().filter(func(d): return int(d.sets) > 0).size()
		sub_text = "%d workout%s in all" % [done, "" if done == 1 else "s"]   # (the last one is named below)
	var sub := LogUI.label(sub_text, 13, LogUI.MUTED)
	sub.clip_text = true
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.add_child(sub)
	var n: int = book.pages.size()
	var badge := LogUI.px("%s  -  %d %s" % [LogStore.KIND_LABELS.get(str(book.kind), "NOTES"), n, ("DAY" if n == 1 else "DAYS") if journal else (("ROUTINE" if n == 1 else "ROUTINES") if str(book.kind) == "routines" else ("PAGE" if n == 1 else "PAGES"))], 8, LogUI.INK)
	badge.add_theme_stylebox_override("normal", LogUI.pad_box(LogUI.GOLD_LIGHT, LogUI.INK, 6, 4))
	meta.add_child(badge)
	inner.add_child(meta)

	if journal:
		# Training's days are listed once, beside its calendar: the card says how it's going.
		inner.add_child(_training_summary(app, book, summaries, days))
		inner.add_child(LogUI.spacer_v())
	else:
		var scroll := ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		inner.add_child(scroll)
		var list := LogUI.vbox(6)
		list.name = "CardPages"
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(list)
		var last := app.last_page_in(book)
		for i in summaries.size():
			list.add_child(_page_row(app, book, summaries[i], i, str(summaries[i].id) == last, journal, days))
		if summaries.is_empty():
			var none := LogUI.label("No %s yet. %s starts one." % ["routines" if str(book.kind) == "routines" else "pages", LogApp.add_label(book)], 14, LogUI.MUTED)
			none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			list.add_child(LogUI.margin(none, 4, 6, 4, 0))

	# OPEN | TODAY / + ROUTINE / + PAGE | EDIT   ...   DELETE (set apart, so it isn't hit by accident)
	var row := LogUI.hbox(6)
	var id: String = book.id
	var program := str(book.kind) == "routines"
	var empty_training: bool = journal and book.pages.is_empty()
	var open := LogUI.button("OPEN", "gold")
	open.name = "CardOpen"
	open.tooltip_text = "Where you left off in this book (Enter, or double-click the book)"
	open.pressed.connect(func(): app.shelf_open(id))
	var add := LogUI.button(LogApp.add_label(book), "gold" if empty_training else "dark")
	add.name = "CardNewPage"
	add.tooltip_text = ("Today's workout - start from last time, a routine or a blank page" if journal else ("A new routine in this program" if program else "New page in this book")) + LogUI.keys(" (Ctrl+N)")
	add.pressed.connect(func():
		app.shelf_book = id
		app.new_page())
	var edit := LogUI.button("EDIT", "dark")
	edit.name = "CardEdit"
	edit.tooltip_text = "Title, colour, note" + LogUI.keys(" (F2)")
	edit.pressed.connect(func(): app.book_dialog(book))
	# A Training book with no days yet: TODAY is the one thing to do (OPEN would do the same).
	var first: Array = [add, edit] if empty_training else [open, add, edit]
	if str(book.kind) == "progress":
		first = [open, edit]
	for b in [open, add, edit]:
		if not b in first:
			b.free()   # (built but not shown on this card: a node outside the tree is never freed for us)
	for b in first:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = maxf(40.0, b.custom_minimum_size.y)   # same height as TapeDeck's card buttons
		row.add_child(b)
	if program:
		var gap := Control.new()
		gap.custom_minimum_size.x = 12
		row.add_child(gap)
		var del := LogUI.button("DELETE", "red")
		del.name = "CardDelete"
		del.tooltip_text = "Move this program to .trash in your library" + LogUI.keys(" (Delete)")
		del.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		del.custom_minimum_size.y = maxf(40.0, del.custom_minimum_size.y)
		del.pressed.connect(func(): app.delete_book_dialog(book))
		row.add_child(del)
	inner.add_child(row)


## The Training card: the last workout and this week in two short lines (the days themselves are
## in the calendar's list - one place, not three).
static func _training_summary(app: LogApp, book: Dictionary, summaries: Array, days: Dictionary) -> Control:
	var v := LogUI.vbox(6)
	v.name = "TrainingSummary"
	var last_sum: Dictionary = {}
	for s in summaries:
		if int(days.get(str(s.id), {}).get("sets", 0)) > 0 and (last_sum.is_empty() or str(s.title) > str(last_sum.title)):
			last_sum = s
	var line := "No workouts yet - TODAY starts your first."
	if not last_sum.is_empty():
		var what := str(last_sum.get("routine", "")) if not str(last_sum.get("routine", "")).is_empty() else str(last_sum.get("tag", ""))
		var sets := int(days.get(str(last_sum.id), {}).get("sets", 0))
		line = "Last workout: %s%s  ·  %d set%s" % [LogJournal.short_date(str(last_sum.title)), ("  ·  " + what) if not what.is_empty() else "", sets, "" if sets == 1 else "s"]
	var l := LogUI.label(line, 15, LogUI.HEADING)
	l.name = "TrainingLast"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	if not summaries.is_empty():
		var wk := app.index.week_totals(LogIndex.week_start(Time.get_date_string_from_system()))
		var w := LogUI.label("%d workout%s this week  ·  %d set%s" % [wk.sessions, "" if wk.sessions == 1 else "s", wk.sets, "" if wk.sets == 1 else "s"], 13, LogUI.MUTED)
		w.name = "TrainingWeek"
		w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(w)
	return v


static func _page_row(app: LogApp, book: Dictionary, sum: Dictionary, i: int, last: bool, journal: bool, days: Dictionary = {}) -> Button:
	var b := Button.new()
	var title := LogJournal.short_date(str(sum.title)) if journal else str(sum.title)
	var label := str(sum.get("routine", "")) if not str(sum.get("routine", "")).is_empty() else str(sum.get("tag", ""))
	if journal and not label.is_empty():
		title += "  ·  " + label
	if not str(sum.conflict).is_empty():   # a sync conflict copy
		title += "  ·  %s's version" % str(sum.conflict)
	b.name = "CardPage_" + str(sum.title)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = ("Where you left off - " if last else "") + (str(sum.first) if not str(sum.first).is_empty() else "Open")
	var fill := LogUI.GOLD_LIGHT if last else LogUI.PAPER_HI
	b.add_theme_stylebox_override("normal", LogUI.box(fill, LogUI.INK, 2))
	b.add_theme_stylebox_override("hover", LogUI.box(LogUI.GOLD_LIGHT, LogUI.INK, 2))
	b.add_theme_stylebox_override("pressed", LogUI.box(LogUI.GOLD, LogUI.INK, 2))
	b.custom_minimum_size.y = 40 if not AppPhone.is_phone() else LogUI.TOUCH
	var row := LogUI.hbox(10)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 10
	row.offset_right = -10
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var num := LogUI.px("%d." % (i + 1), 8, LogUI.MUTED)
	num.custom_minimum_size.x = 28
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(num)
	var t := LogUI.label(title, 15, LogUI.HEADING)
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(t)
	var right := "%d w" % int(sum.words) if int(sum.words) > 0 else "EMPTY"
	if journal:
		var sets := int(days.get(str(sum.id), {}).get("sets", 0))
		right = "%d set%s" % [sets, "" if sets == 1 else "s"] if sets > 0 else "planned" if int(sum.words) > 0 else "EMPTY"
	elif str(book.kind) == "routines":
		var ex := LogIndex.parse_body(str(app.store.load_page(book, str(sum.id)).body)).size()
		right = "%d exercise%s" % [ex, "" if ex == 1 else "s"] if ex > 0 else right
	var w := LogUI.label(right, 13, LogUI.MUTED)
	w.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(w)
	for c in row.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.size_flags_vertical = Control.SIZE_FILL
	b.add_child(row)
	var bid: String = book.id
	var pid: String = sum.id
	b.pressed.connect(func(): app.open_page(bid, pid))
	return b


static func _footer(app: LogApp) -> Control:
	var bar := PanelContainer.new()
	var s := LogUI.box(LogUI.WOOD, LogUI.INK, 0)
	s.border_width_top = 2
	s.content_margin_left = 12
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	bar.add_theme_stylebox_override("panel", s)
	var row := LogUI.hbox(14)
	bar.add_child(row)
	var lib := LogUI.px(app.library_name().to_upper(), 8, LogUI.GOLD)
	lib.name = "LibraryName"
	lib.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lib.tooltip_text = "This library is one person's: their Training, programs, Notes and profile"
	row.add_child(lib)
	var label := LogUI.px("SAVED IN", 8, LogUI.GOLD_LIGHT)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	var path := LogUI.label(AppPhone.show_path(app.store.root), 13, LogUI.ON_WOOD)
	path.name = "SavedIn"
	path.tooltip_text = "Every page is a plain-text Markdown file - open them in any editor"
	path.clip_text = true
	path.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	path.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	path.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(path)
	# "phone synced 2 min ago" (PC) / "last synced ..." (phone); nothing until something is paired.
	var st := app.sync.footer_text() if app.sync != null else ""
	if not st.is_empty():
		var sl := LogUI.label(st, 13, LogUI.GOLD_LIGHT)
		sl.name = "SyncStatus"
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sl.tooltip_text = "Wi-Fi sync with your %s: SETTINGS > SYNC WITH %s" % (["phone", "PHONE"] if not AppPhone.is_phone() else ["PC", "PC"])
		row.add_child(sl)
		var tick := Timer.new()   # ("2 min ago" keeps up while the shelf is open)
		tick.wait_time = 30.0
		tick.autostart = true
		tick.timeout.connect(func(): sl.text = app.sync.footer_text())
		sl.add_child(tick)
		if AppPhone.is_phone():   # (no room for both on a phone: the folder is in SETTINGS)
			label.visible = false
			path.visible = false
			sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sw := LogUI.button("SWITCH LIBRARY", "dark")
	sw.name = "SwitchLibrary"
	sw.tooltip_text = "Another person's logbook, or a new one - each library has its own books and profile"
	sw.pressed.connect(app.library_dialog)
	row.add_child(sw)
	var open := LogUI.button("OPEN FOLDER", "dark")
	open.visible = not AppPhone.is_phone()   # (no file manager to open on a phone)
	open.name = "OpenFolder"
	open.pressed.connect(func(): OS.shell_open(ProjectSettings.globalize_path(app.store.root)))
	row.add_child(open)
	return bar


## Right-click a book: the same actions as the card.
static func _book_menu(app: LogApp, spine: Control, id: String) -> void:
	var book := app.store.find_book(id)
	var menu := PopupMenu.new()
	menu.name = "BookMenu"
	menu.add_item("Open", 1)
	if str(book.kind) != "progress":
		menu.add_item({"journal": "Today", "routines": "+ Routine"}.get(str(book.kind), "+ Page"), 2)
	menu.add_item("Edit...", 3)
	if not AppPhone.is_phone(): menu.set_item_accelerator(menu.get_item_index(3), KEY_F2)
	menu.add_item("Send (.logbook file)", 5)
	if str(book.kind) == "routines":
		menu.add_separator()
		menu.add_item("Delete program...", 4)
		if not AppPhone.is_phone(): menu.set_item_accelerator(menu.get_item_index(4), KEY_DELETE)
	spine.add_child(menu)
	menu.id_pressed.connect(func(item: int):
		if item == 1:
			app.shelf_open(id)
		elif item == 2:
			app.shelf_book = id
			app.new_page()
		elif item == 3:
			app.book_dialog(app.store.find_book(id))
		elif item == 4:
			app.delete_book_dialog(app.store.find_book(id))
		elif item == 5:
			app.send_book(app.store.find_book(id)))
	menu.popup_hide.connect(menu.queue_free)
	menu.reset_size()
	var p := spine.get_global_mouse_position()
	menu.position = Vector2i(Vector2(minf(p.x, app.get_viewport_rect().size.x - menu.get_contents_minimum_size().x - 8.0), p.y + 2))
	menu.popup()
