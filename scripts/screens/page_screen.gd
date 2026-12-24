class_name LogPageScreen
extends RefCounted

## PAGE: a workout (or a plain note): the workout editor on fixed-width paper, the LAST TIME panel
## beside it, totals + SAVED under it, and on training days the rest timer in the top bar.
## Focus mode (F11) drops the bars and panel.

const PAGE_WIDTH := 800


static func build(app: LogApp, root: VBoxContainer) -> void:
	var phone := AppPhone.is_phone()
	var book := app.current_book()
	var tools := LogApp.workout_tools_on(book)
	var training := str(book.kind) == "journal"
	var weekly := str(book.kind) == "progress"   # Progress's weekly pages: read-only until ADD NOTES
	if not app.focus_writing:
		var find := LogUI.button("FIND", "dark", "Ctrl+K")
		find.name = "FindButton"
		find.tooltip_text = "Find a page, a line you wrote, or an action (Ctrl+K)"
		find.pressed.connect(app.find_dialog)
		# (A narrow window moves the leftmost into MORE first - the rest timer stays longest.)
		var buttons: Array = [find]
		if tools and not phone:   # (phone: LAST TIME and the rest timer are on the key bar)
			var last := LogUI.button("LAST TIME", "dark" if not app.show_last else "gold")
			last.name = "LastTimeButton"
			last.tooltip_text = "Show/hide the LAST TIME panel (Ctrl+R)"
			last.pressed.connect(app.toggle_last)
			buttons.append(last)
		if training and not phone:
			buttons.append(_rest_cluster(app))
		if weekly:
			var notes := LogUI.button("DONE" if app.progress_notes else "ADD NOTES", "gold" if app.progress_notes else "dark")
			notes.name = "WeekNotes"
			notes.tooltip_text = "Write under [Your notes] - the analysis above stays as it was written"
			notes.pressed.connect(func():
				app.progress_notes = not app.progress_notes
				app.save_now()
				app.open_page(book.id, str(app.page.id))
				if app.progress_notes and app.editor != null:
					app.editor.set_caret_line(app.editor.get_line_count() - 1)
					app.editor.set_caret_column(app.editor.get_line(app.editor.get_line_count() - 1).length())
					app.editor.grab_focus.call_deferred())
			buttons.append(notes)
		buttons.append(_page_menu(app, book))
		root.add_child(app.top_bar([["SHELF", app.show_shelf], [str(book.title).to_upper(), func(): app.open_book(book.id)], [(LogJournal.long_date(str(app.page.title)) if training else str(app.page.title)).to_upper()]], buttons))

	var main := LogUI.hbox(16)
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.alignment = BoxContainer.ALIGNMENT_CENTER
	var mg := 16 if not phone else 6
	root.add_child(LogUI.margin(main, mg, mg, mg, mg))
	main.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL

	var paper := LogUI.panel(LogUI.PAPER, 0)
	paper.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	main.add_child(paper)
	# About 44 characters of the writing size plus both margins; narrower (down to 480) when the
	# window can't fit it beside the LAST TIME panel (~a quarter of the width, 280-360).
	var with_panel := tools and app.show_last and not app.focus_writing
	var fit := func():
		if not is_instance_valid(paper) or not is_instance_valid(main):
			return
		var width := app.content_width()
		if phone:   # phone: the paper fills the width; LAST TIME is a sheet under the page
			paper.custom_minimum_size.x = app.get_viewport_rect().size.x - 12.0
			return
		var room_for_panel := with_panel and width >= 480.0 + 280.0 + 16.0
		var panel_w := clampf(width * 0.24, 280.0, 360.0) if room_for_panel else 0.0
		var side_node := main.get_node_or_null("LastSide")
		if side_node != null:
			side_node.custom_minimum_size.x = panel_w
			side_node.visible = room_for_panel
		var page_w := maxf(PAGE_WIDTH, float(app.setting("size")) * 44.0)
		var avail := width - (panel_w + 16.0 if room_for_panel else 0.0)
		paper.custom_minimum_size.x = clampf(avail, minf(480.0, width), page_w)
	main.resized.connect(fit)
	LogUI.on_width(main, func(_w): fit.call())
	app.set_meta("page_fit", fit)
	fit.call_deferred()
	var col := LogUI.vbox(0)
	paper.add_child(col)

	# Title row: training days are named by their date (not editable); others have a title.
	var head := LogUI.hbox(10)
	var title := LineEdit.new()
	title.name = "PageTitle"
	title.text = str(app.page.title)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", LogUI.pixel_font)
	title.add_theme_font_size_override("font_size", 16 if not phone else 11)
	title.add_theme_color_override("font_color", LogUI.HEADING)
	title.add_theme_color_override("font_uneditable_color", LogUI.HEADING)
	title.add_theme_color_override("caret_color", LogUI.INK)
	title.add_theme_color_override("selection_color", Color(LogUI.GOLD, 0.5))
	title.add_theme_stylebox_override("normal", LogUI.pad_box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 4, 6))
	title.add_theme_stylebox_override("focus", LogUI.pad_box(Color(LogUI.PAPER_HI, 0.8), LogUI.BORDER, 4, 6))
	title.add_theme_stylebox_override("read_only", LogUI.pad_box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 4, 6))
	title.text_changed.connect(func(_t): app.mark_dirty())
	title.text_submitted.connect(func(_t): app.save_now(); app.editor.grab_focus())
	title.focus_exited.connect(func(): if app.dirty: app.save_now())
	head.add_child(title)
	if training and str(app.page.title).length() == 10:
		title.text = LogJournal.long_date(str(app.page.title)).to_upper()
		title.editable = false
		title.focus_mode = Control.FOCUS_NONE
	elif weekly:   # (Progress names its own pages)
		title.editable = false
		title.focus_mode = Control.FOCUS_NONE
	else:
		app.title_edit = title
	var routine := str(app.page.get("routine", ""))
	if not routine.is_empty():
		head.add_child(LogUI.label("from " + routine, 13, LogUI.MUTED))
	var head_box := LogUI.margin(head, 14 if not phone else 8, 12 if not phone else 6, 14 if not phone else 8, 4)
	head_box.name = "PageHead"   # (phone: hidden while the keyboard is up)
	# Phone: a training day's date is already in the top bar - the page starts with its first line.
	if not (phone and training and not title.editable):
		col.add_child(head_box)
	else:
		head_box.free()
	var cf := LogStore.conflict_of(str(app.page.get("file", "")))
	if not cf.is_empty() and not weekly:
		col.add_child(_conflict_bar(app, book, cf))

	var editor := LogWorkoutEdit.new(app.index)
	editor.name = "Editor"
	editor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	editor.clip_contents = true   # (two-line margin totals of a line scrolled half out stay inside the page)
	editor.page_id = str(app.page.id)
	editor.page_date = LogIndex.page_date(app.page) if training else "9999-12-31"
	for t in LogIndex.planned_of(app.page):
		editor.planned[str(t).strip_edges()] = true
	editor.units = str(app.setting("units"))
	editor.workout_tools = tools
	if not tools or phone:   # notes and Progress pages are prose, and a phone is narrow: wrap long lines
		editor.set_deferred("wrap_mode", TextEdit.LINE_WRAPPING_BOUNDARY)
	editor.text = str(app.page.body)
	app.style_editor(editor)
	editor.placeholder_text = "[Pull]\nRing row  3x12 @ +10kg\nL-sit  12s, 10s, 10s\n\nTab finishes names and fills last time's numbers" if tools else "Start writing..."
	editor.add_theme_color_override("font_placeholder_color", Color(LogUI.MUTED, 0.6))
	# (TextEdit emits text_changed deferred, also for the text set above - ignore no-op changes.)
	editor.text_changed.connect(func():
		if editor.text != str(app.page.body):
			app.mark_dirty()
		_refresh_status(app))
	editor.exercise_started.connect(func(key):
		app.rest_exercise_started(key)
		_refresh_last(app))
	editor.set_logged.connect(app.rest_set_logged)
	editor.rest_target_changed.connect(app.rest_focus)
	col.add_child(editor)
	app.editor = editor
	editor.clear_undo_history()
	if weekly:
		# Read like a printed page: padding, headings in colour ([Muscles ...]), no caret line.
		editor.editable = app.progress_notes
		editor.highlight_current_line = app.progress_notes
		var pad := LogUI.box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0)
		pad.content_margin_left = 22 if not phone else 10
		pad.content_margin_right = 22 if not phone else 10
		pad.content_margin_top = 10
		for st in ["normal", "focus", "read_only"]:
			editor.add_theme_stylebox_override(st, pad)
		editor.add_theme_color_override("font_readonly_color", LogUI.TEXT)

	var bar := LogUI.hbox(18)
	var bs := PanelContainer.new()
	bs.name = "PageFoot"   # (phone: hidden while the keyboard is up)
	var bst := LogUI.box(Color(0, 0, 0, 0), LogUI.BORDER, 0)
	bst.border_width_top = 2
	bst.content_margin_left = 16
	bst.content_margin_right = 16
	bst.content_margin_top = 8
	bst.content_margin_bottom = 8
	bs.add_theme_stylebox_override("panel", bst)
	bs.add_child(bar)
	app.status_label = LogUI.label("", 14, LogUI.MUTED)
	app.status_label.name = "PageTotals"
	app.status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if phone:   # narrow: wrap the totals onto a second line instead of cutting them off
		app.status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		app.status_label.add_theme_font_size_override("font_size", 13)
	else:
		app.status_label.clip_text = true
	bar.add_child(app.status_label)
	app.saved_label = LogUI.px("SAVED", 8, LogUI.LEAF)
	app.saved_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	bar.add_child(app.saved_label)
	col.add_child(bs)
	if phone and tools:
		col.add_child(_key_bar(app, training))

	if with_panel:
		var side := LogUI.panel(LogUI.CARD, 14)
		side.name = "LastSide"
		if phone:   # a sheet between the page and its totals, about a third of the room left
			col.add_child(side)
			col.move_child(side, bs.get_index())
			side.clip_contents = true
			var fit_sheet := func():
				if is_instance_valid(side):
					side.custom_minimum_size.y = clampf(app.root_box.size.y * 0.3, 90.0, 240.0)
			var sheet_root = app.root_box
			sheet_root.resized.connect(fit_sheet)
			# (tree_exiting also fires when the sidebar re-parents the page, before the sheet is freed)
			side.tree_exiting.connect(func():
				if is_instance_valid(sheet_root) and sheet_root.resized.is_connected(fit_sheet):
					sheet_root.resized.disconnect(fit_sheet))
			fit_sheet.call()
		else:
			side.custom_minimum_size.x = 300
			main.add_child(side)
		var side_col := LogUI.vbox(10)
		side.add_child(side_col)
		var tabs := LogUI.hbox(6)
		var tab_list := [["last", "LAST TIME", "SideTabLast", "The last times you did this exercise (Ctrl+R hides the panel)"],
				["ref", "REFERENCE", "SideTabRef", "What TrainLog reads on this line: muscles, tendons, how to write it (Ctrl+E)"]]
		if phone:   # (the key bar's LAST TIME already names the sheet: one switch to the other view)
			tab_list = [["ref", "REFERENCE  >", "SideTabRef", ""]] if app.side_tab == "last" else [["last", "<  LAST TIME", "SideTabLast", ""]]
		for tb in tab_list:
			var b := LogUI.button(str(tb[1]), "gold" if app.side_tab == tb[0] else "dark")
			if phone:
				b.size_flags_horizontal = Control.SIZE_SHRINK_END
			b.name = str(tb[2])
			b.tooltip_text = str(tb[3])
			if not phone:
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.custom_minimum_size.x = 0
			var which: String = tb[0]
			b.pressed.connect(func(): app.set_side_tab(which))
			tabs.add_child(b)
		side_col.add_child(tabs)
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		side_col.add_child(scroll)
		app.last_box = LogUI.vbox(8)
		app.last_box.name = "LastBox"
		app.last_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(app.last_box)
		editor.caret_changed.connect(func(): _refresh_last(app))
		editor.text_changed.connect(func(): _refresh_last(app))

	_refresh_status(app)
	_refresh_last(app)
	if training:
		var cur := editor.current_exercise()
		app.rest_key = str(cur.get("rest_key", ""))
		app.rest_fresh = false
		app._rest_show.call_deferred()
	if not phone:   # a phone opens the page to read; a tap brings up the keyboard
		editor.grab_focus.call_deferred()


## Phone: the keys a workout line needs (the phone keyboard hides x , @ behind a symbols page),
## Tab (finish the name / fill last time's numbers), LAST TIME, and on training days the rest timer.
## Sits just above the on-screen keyboard. Its buttons never take focus, so the keyboard stays up.
## A sync conflict copy: whose version this is, and the two ways out (keep this one / delete it).
static func _conflict_bar(app: LogApp, book: Dictionary, cf: Dictionary) -> Control:
	var phone := AppPhone.is_phone()
	var has_other: bool = book.pages.any(func(e): return str(e.file) == str(cf.original))
	var bar := PanelContainer.new()
	bar.name = "ConflictBar"
	bar.add_theme_stylebox_override("panel", LogUI.pad_box(LogUI.GOLD_LIGHT, LogUI.PLUM, 10 if not phone else 8, 8))
	var v := LogUI.vbox(8)
	bar.add_child(v)
	var other := str(cf.original).get_basename()
	if str(book.kind) == "journal":
		other = LogJournal.short_date(other)
	var text := "%s's version, kept by the sync on %s because this page changed on both. The other version is \"%s\": keep the one you want." \
		% [str(cf.peer), LogJournal.short_date(str(cf.date)), other]
	if not has_other:
		text = "%s's version, kept by the sync on %s. The other version was deleted - keep this one to make it the page again." % [str(cf.peer), LogJournal.short_date(str(cf.date))]
	var l := LogUI.label(text, 14 if not phone else 13, LogUI.INK)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 120
	v.add_child(l)
	var row := LogUI.hbox(8)
	var keep := LogUI.button("KEEP THIS ONE", "gold")
	keep.name = "ConflictKeep"
	keep.tooltip_text = "Puts this text into \"%s\" (its old text stays in that page's history) and removes this copy" % other if has_other else "Makes this the page"
	keep.pressed.connect(func(): app.resolve_conflict(true))
	row.add_child(keep)
	if has_other:
		var del := LogUI.button("DELETE THIS ONE", "red")
		del.name = "ConflictDelete"
		del.tooltip_text = "Moves this copy to .trash; \"%s\" stays as it is" % other
		del.pressed.connect(func(): app.resolve_conflict(false))
		row.add_child(del)
	row.add_child(LogUI.spacer())
	v.add_child(row)
	return LogUI.margin(bar, 14 if not phone else 8, 6, 14 if not phone else 8, 4)


static func _key_bar(app: LogApp, training: bool) -> Control:
	var bar := PanelContainer.new()
	bar.name = "KeyBar"
	var st := LogUI.box(LogUI.WOOD, LogUI.INK, 0)
	st.border_width_top = 2
	st.content_margin_left = 4
	st.content_margin_right = 4
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	bar.add_theme_stylebox_override("panel", st)
	var col := LogUI.vbox(4)
	bar.add_child(col)
	var keys := LogUI.hbox(3)
	col.add_child(keys)
	# 8 keys in a row stay >= 44 px wide on a 400 px phone; TAB goes on the row below.
	for k in [["x", "x"], [",", ", "], ["s", "s"], ["@", " @ "], ["kg", "kg"], ["%", "%"], ["f", "f"], ["\"", "\""]]:
		var b := LogUI.button(str(k[0]), "paper")
		b.name = "Key_" + {"TAB": "tab", ",": "comma", "@": "at", "%": "pct", "\"": "quote"}.get(k[0], str(k[0]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.x = 0
		var put: String = k[1]
		b.pressed.connect(func(): key_press(app, put))
		keys.add_child(b)
	var row := LogUI.hbox(4)
	col.add_child(row)
	var tab := LogUI.button("TAB", "paper")
	tab.name = "Key_tab"
	tab.custom_minimum_size.x = 60
	tab.pressed.connect(func(): key_press(app, "\t"))
	row.add_child(tab)
	var last := LogUI.button("LAST TIME", "dark" if not app.show_last else "gold")
	last.name = "LastTimeButton"
	last.pressed.connect(app.toggle_last)
	row.add_child(last)
	row.add_child(LogUI.spacer())
	if training:
		row.add_child(_rest_cluster(app))
	return bar


## A key-bar press: type it at the caret (Tab = accept the suggestion, as on desktop).
static func key_press(app: LogApp, put: String) -> void:
	var ed := app.editor
	if ed == null:
		return
	if put == "\t":
		if not ed.accept_suggestion():
			app.flash("Nothing to fill in - type the start of a name first")
	else:
		var line := ed.get_line(ed.get_caret_line())
		var col := ed.get_caret_column()
		# no doubled spaces around " @ " and ", "
		if put.begins_with(" ") and col > 0 and line[col - 1] == " ":
			put = put.substr(1)
		ed.insert_text_at_caret(put)
	if not ed.has_focus():
		ed.grab_focus()


## Top bar on training days: REST 2:00 (click starts/stops) with - / +, and the exercise it's for
## while a new exercise is starting.
static func _rest_cluster(app: LogApp) -> Control:
	var row := LogUI.hbox(4)
	row.name = "RestCluster"
	row.set_meta("menu_text", "Rest timer: start / stop")
	row.set_meta("menu_action", app.rest_toggle)
	var for_label := LogUI.px("", 8, LogUI.GOLD_LIGHT)
	for_label.name = "RestFor"
	for_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for_label.clip_text = true
	for_label.custom_minimum_size.x = 0
	row.add_child(for_label)
	var minus := LogUI.button("-", "dark")
	minus.name = "RestMinus"
	minus.tooltip_text = "15 s less rest for this exercise (Alt+Down)"
	minus.pressed.connect(func(): app.rest_step(-1))
	row.add_child(minus)
	var chip := LogUI.button("REST 2:00", "paper")
	chip.name = "RestChip"
	chip.custom_minimum_size.x = 104
	chip.pressed.connect(app.rest_toggle)
	row.add_child(chip)
	var plus := LogUI.button("+", "dark")
	plus.name = "RestPlus"
	plus.tooltip_text = "15 s more rest for this exercise (Alt+Up)"
	plus.pressed.connect(func(): app.rest_step(1))
	row.add_child(plus)
	return row


static func _refresh_status(app: LogApp) -> void:
	if app.editor == null or app.status_label == null:
		return
	if not app.editor.workout_tools:
		var words := LogStore.word_count(app.editor.text)
		app.status_label.text = "%d word%s" % [words, "" if words == 1 else "s"]
		return
	var t := app.editor.totals()
	var parts: PackedStringArray = []
	if t.compounds > 0:   # (then the compounds say more than the exercise count)
		parts.append("%d compound%s" % [t.compounds, "" if t.compounds == 1 else "s"])
	else:
		parts.append("%d exercise%s" % [t.exercises, "" if t.exercises == 1 else "s"])
	parts.append("%d set%s" % [t.sets, "" if t.sets == 1 else "s"])
	if t.chains > 0:
		parts.append("%d chain%s" % [t.chains, "" if t.chains == 1 else "s"])
	if t.reps > 0:
		parts.append("%d reps" % t.reps)
	if t.seconds > 0:
		parts.append("%s held" % LogParse.format_time(t.seconds))
		parts.append("%s rep-eq" % LogParse.fmt_eq(t.rep_eq))
	if t.load_s > 0.0:
		parts.append("≈%s under load" % LogParse.format_time(roundi(t.load_s)))
	app.status_label.tooltip_text = ("Longest continuous set ≈%s.\n" % LogParse.format_time(roundi(t.longest_s)) if t.load_s > 0.0 else "") + "Rep-eq: reps + seconds held ÷ %d (holds under %d s don't count).\nUnder load: holds as written + about %d s a rep + %d s per switch in a compound - an estimate." % [
		int(LogParse.HOLD_S_PER_REP), LogParse.HOLD_MIN_S, int(LogParse.REP_TEMPO_S), LogParse.TRANSITION_S]
	var planned := app.editor.planned_left().size()
	if planned > 0:
		parts.append("%d planned" % planned)
	app.status_label.text = "  ·  ".join(parts)


## LAST TIME: the exercise on the caret line (or the nearest one above it): its last sessions,
## best set and a small volume chart.
static func _refresh_last(app: LogApp) -> void:
	var box := app.last_box
	if box == null or app.editor == null or not is_instance_valid(box):
		return
	if app.side_tab == "ref":
		LogReference.refresh(app, box)
		return
	var e := app.editor.current_exercise()
	var key := str(e.get("key", ""))
	var sig := "last|" + key + "|" + str(app.index._scanned_ms)
	if box.has_meta("sig") and box.get_meta("sig") == sig:
		return
	box.set_meta("sig", sig)
	for c in box.get_children():
		box.remove_child(c)   # now, so the new rows keep their names (LastName, LastRow...)
		c.queue_free()
	if key.is_empty():
		var hint := LogUI.label("Put the cursor on an exercise to see the last times you did it.", 14, LogUI.MUTED)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(hint)
		return
	var title := LogUI.px(str(e.name).to_upper(), 8, LogUI.HEADING)
	title.name = "LastName"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	var list := app.index.sessions(key, app.editor.page_id, app.editor.page_date)
	if list.is_empty():
		var none := LogUI.label("First time - nothing logged before this day.", 14, LogUI.MUTED)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(none)
		return
	for s in list.slice(0, 5):
		var row := LogUI.hbox(8)
		row.name = "LastRow%d" % (box.get_child_count())
		row.add_child(LogUI.label(LogJournal.short_date(str(s.date)), 14, LogUI.MUTED))
		var n := LogUI.label(str(s.get("shown", s.numbers)), 14, LogUI.TEXT)
		n.clip_text = true
		n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		n.tooltip_text = str(s.numbers)
		row.add_child(n)
		box.add_child(row)
	var best := LogIndex.best_of(list)
	var best_s: Dictionary = {}
	for s in list:
		if s.best == best:
			best_s = s
			break
	var unit := "s" if str(best_s.get("unit", "reps")) == "s" else " reps"
	var load := "" if absf(float(best[0])) < 0.01 else "  @ " + LogIndex.best_text(best, best_s).get_slice(" @ ", 1).get_slice(" · ", 0)
	var strength: PackedStringArray = []
	if not (best_s.get("ratio", {}) as Dictionary).is_empty():
		strength.append(str(best_s.ratio.text))
	if not (best_s.get("e1rm", {}) as Dictionary).is_empty():
		strength.append(LogParse.e1rm_text(best_s.e1rm, str(app.setting("units"))))
	var bl := LogUI.label("★ Best: %d%s%s\n%s%s" % [best[1], unit, load, LogJournal.short_date(str(best_s.date)),
		("   ·   " + "  ·  ".join(strength)) if not strength.is_empty() else ""], 13, LogUI.INK)
	bl.tooltip_text = "×BW: strength relative to your bodyweight that day. e1RM: estimated one-rep max (Epley), from sets of 10 reps or fewer."
	bl.name = "LastBest"
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.add_theme_stylebox_override("normal", LogUI.pad_box(LogUI.GOLD_LIGHT, LogUI.INK, 8, 6))
	box.add_child(bl)
	# volume per session, oldest -> newest (last 8)
	var vols: Array = list.slice(0, 8).map(func(s): return int(s.total))
	vols.reverse()
	var top := 1
	for v in vols:
		top = maxi(top, v)
	var spark := LogUI.hbox(4)
	spark.custom_minimum_size.y = 50
	for v in vols:
		var bar := Panel.new()
		bar.custom_minimum_size = Vector2(14, maxf(6.0, 46.0 * v / top))
		bar.size_flags_vertical = Control.SIZE_SHRINK_END
		bar.add_theme_stylebox_override("panel", LogUI.box(LogUI.LEAF, LogUI.INK, 2))
		bar.tooltip_text = str(v)
		spark.add_child(bar)
	box.add_child(spark)
	box.add_child(LogUI.label("Volume per session (reps or seconds)", 12, LogUI.MUTED))
	var more := LogUI.button("ALL SESSIONS + CHART", "dark")
	more.name = "LastMore"
	more.tooltip_text = "Every session of this exercise and its last 12 weeks"
	more.pressed.connect(func(): app.open_exercise(key))
	box.add_child(more)


## The page's "..." menu: history, focus, move, delete. (The rest timer is on the top bar / key bar
## only.) When the top bar runs out of room, these items join its MORE menu instead of a second
## overflow button beside it (top_bar reads the "overflow_fill" / "overflow_act" metas).
static func _page_menu(app: LogApp, book: Dictionary) -> Button:
	var more := LogUI.button("..." if not AppPhone.is_phone() else "PAGE", "dark")
	more.name = "PageMenu"
	more.tooltip_text = "History, focus, move, delete"
	var menu := PopupMenu.new()
	menu.name = "PageMenuPopup"
	more.add_child(menu)
	var fill_into := func(m: PopupMenu, base: int):
		m.add_item("History", base + 3)
		if not AppPhone.is_phone(): m.set_item_accelerator(m.get_item_index(base + 3), KEY_MASK_CTRL | KEY_H)
		m.add_item("Focus", base + 4)
		if not AppPhone.is_phone(): m.set_item_accelerator(m.get_item_index(base + 4), KEY_F11)
		if str(book.kind) != "journal" and app.store.books.size() > 1:
			var mv := PopupMenu.new()
			var targets: Array = app.store.books.filter(func(b): return b.id != book.id and str(b.kind) in ["notes", "routines"])
			for i in targets.size():
				mv.add_item(str(targets[i].title), 100 + i)
			mv.id_pressed.connect(func(id): app.move_page_to(targets[id - 100]))
			if not targets.is_empty():
				m.add_submenu_node_item("Move to book", mv, base + 5)
		m.add_separator()
		m.add_item("Delete page...", base + 20)
	var act := func(id: int):
		if id == 3:
			app.open_history()
		elif id == 4:
			app.toggle_focus()
		elif id == 20:
			app.delete_page_dialog()
	more.set_meta("overflow_fill", func(m: PopupMenu): fill_into.call(m, 1000))
	more.set_meta("overflow_act", func(id: int): act.call(id - 1000))
	var fill := func():
		menu.clear()
		for c in menu.get_children():
			c.queue_free()
		fill_into.call(menu, 0)
	menu.id_pressed.connect(act)
	more.pressed.connect(func():
		fill.call()
		var anchor: Control = more if more.is_visible_in_tree() else app.find_child("TopMore", true, false)
		menu.reset_size()
		var x := minf(anchor.global_position.x, app.get_viewport_rect().size.x - menu.get_contents_minimum_size().x - 8.0)
		menu.position = Vector2i(Vector2(x, anchor.global_position.y + anchor.size.y + 2))
		menu.popup())
	return more
