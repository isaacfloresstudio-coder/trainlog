class_name LogJournal
extends RefCounted

## A journal book: a month calendar (days you wrote are gold, today outlined) beside the entries,
## newest first. Click any day up to today to write in it; Ctrl+N / TODAY opens today's page.

const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
const DAYS := ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]


## "2026-12-05" -> "Saturday, December 5, 2026"
static func long_date(date: String) -> String:
	if date.length() != 10 or date[4] != "-":
		return date
	var d := Time.get_datetime_dict_from_datetime_string(date + "T12:00:00", true)
	var wd := (int(d.weekday) + 6) % 7   # Time: 0 = Sunday
	return "%s, %s %d, %d" % [DAYS[wd], MONTHS[int(d.month) - 1], int(d.day), int(d.year)]


## "2026-12-01" -> "Tue, Dec 1" (lists, where the long form doesn't fit)
static func short_date(date: String) -> String:
	var long := long_date(date)
	if long == date:
		return date
	var parts := long.split(", ")
	return "%s, %s" % [parts[0].left(3), parts[1].left(3) + parts[1].substr(parts[1].find(" "))]


static func days_in_month(month: String) -> int:
	var y := int(month.left(4))
	var m := int(month.substr(5, 2))
	if m == 2:
		return 29 if (y % 4 == 0 and y % 100 != 0) or y % 400 == 0 else 28
	return 30 if m in [4, 6, 9, 11] else 31


static func shift_month(month: String, by: int) -> String:
	var y := int(month.left(4))
	var m := int(month.substr(5, 2)) - 1 + by
	y += floori(m / 12.0)
	m = posmod(m, 12)
	return "%04d-%02d" % [y, m + 1]


static func build(app: LogApp, root: VBoxContainer) -> void:
	var book := app.current_book()
	var today := Time.get_date_string_from_system()
	if app.journal_month.is_empty():
		app.journal_month = today.left(7)
	var settings := LogUI.button("EDIT", "dark")
	settings.name = "BookEdit"
	settings.tooltip_text = "Edit book: title, colour, note" + LogUI.keys(" (F2)")
	settings.pressed.connect(func(): app.book_dialog(book))
	var today_btn := LogUI.button("TODAY", "gold", "Ctrl+N")
	today_btn.name = "JournalToday"
	today_btn.set_meta("keep_visible", true)   # (a phone: TODAY stays on the bar, not in MORE)
	today_btn.pressed.connect(app.new_page)
	root.add_child(app.top_bar([["SHELF", app.show_shelf], [str(book.title).to_upper()]], [settings, today_btn]))

	var phone := AppPhone.is_phone()
	var main: BoxContainer = LogUI.hbox(16) if not phone else LogUI.vbox(8)   # phone: calendar above the list
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(LogUI.margin(main, 16 if not phone else 6, 16 if not phone else 6, 16 if not phone else 6, 16 if not phone else 6))
	main.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL

	# Calendar (desktop: in its own scroll, so a short window still reaches EXERCISES + CHARTS)
	var small := not phone and app.content_width() < 760.0   # (a 640 px window: smaller days)
	var cell := Vector2(40, 38) if small else (Vector2(48, 44) if not phone else Vector2(LogUI.TOUCH, LogUI.TOUCH))
	var cal := LogUI.panel(LogUI.PAPER, 16 if not phone and not small else (12 if small else 8))
	cal.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if phone:
		main.add_child(cal)
	else:
		var cal_w := cell.x * 7.0 + 36.0 + (24.0 if small else 32.0)
		var cal_scroll := ScrollContainer.new()
		cal_scroll.name = "CalendarScroll"
		cal_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		cal_scroll.custom_minimum_size.x = maxf(cal_w, clampf(app.content_width() * 0.55, 0.0, 420.0)) + 14.0
		cal_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cal_scroll.add_child(LogUI.margin(cal, 0, 0, 14, 4))
		cal.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
		main.add_child(cal_scroll)
		LogUI.on_width(main, func(_w: float):
			# (in place, not by rebuilding: a rebuild would close the START FROM dialog over it)
			var c := Vector2(40, 38) if app.content_width() < 760.0 else Vector2(48, 44)
			for d in cal.find_children("Day_*", "Button", true, false) + cal.find_children("DayHead_*", "Label", true, false):
				d.custom_minimum_size = c if d is Button else Vector2(c.x, 0)
			cal_scroll.custom_minimum_size.x = maxf(c.x * 7.0 + 36.0 + 32.0, clampf(app.content_width() * 0.55, 0.0, 420.0)) + 14.0)
	var cv := LogUI.vbox(12)
	cal.add_child(cv)
	var nav := LogUI.hbox(8)
	var prev := LogUI.button("<")
	prev.name = "MonthPrev"
	prev.pressed.connect(func(): app.journal_month = shift_month(app.journal_month, -1); app.open_book(book.id))
	nav.add_child(prev)
	var title := LogUI.px("%s %s" % [MONTHS[int(app.journal_month.substr(5, 2)) - 1].to_upper(), app.journal_month.left(4)], 8)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nav.add_child(title)
	var next := LogUI.button(">")
	next.name = "MonthNext"
	next.disabled = app.journal_month >= today.left(7)
	next.pressed.connect(func(): app.journal_month = shift_month(app.journal_month, 1); app.open_book(book.id))
	nav.add_child(next)
	cv.add_child(nav)
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	for d in ["MO", "TU", "WE", "TH", "FR", "SA", "SU"]:
		var l := LogUI.px(d, 8, LogUI.MUTED)
		l.name = "DayHead_" + d
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size.x = cell.x
		grid.add_child(l)
	var written := app.store.journal_days(book)
	var first := Time.get_datetime_dict_from_datetime_string(app.journal_month + "-01T12:00:00", true)
	for i in (int(first.weekday) + 6) % 7:
		grid.add_child(Control.new())
	for day in range(1, days_in_month(app.journal_month) + 1):
		var date := "%s-%02d" % [app.journal_month, day]
		var b := Button.new()
		b.name = "Day_" + date
		b.text = str(day)
		b.custom_minimum_size = cell
		b.focus_mode = Control.FOCUS_NONE
		b.disabled = date > today
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.tooltip_text = long_date(date)
		var fill := LogUI.GOLD if written.has(date) else LogUI.PAPER_HI
		var border := LogUI.INK if date == today else (LogUI.INK if written.has(date) else LogUI.BORDER)
		var normal := LogUI.box(fill, border, 4 if date == today else 2)
		b.add_theme_stylebox_override("normal", normal)
		b.add_theme_stylebox_override("hover", LogUI.box(LogUI.GOLD_LIGHT, LogUI.INK, 2))
		b.add_theme_stylebox_override("pressed", LogUI.box(LogUI.GOLD, LogUI.INK, 2))
		b.add_theme_stylebox_override("disabled", LogUI.box(Color(LogUI.PAPER, 0.5), Color(LogUI.BORDER, 0.4), 1))
		b.add_theme_color_override("font_color", LogUI.INK)
		b.add_theme_color_override("font_disabled_color", Color(LogUI.MUTED, 0.5))
		b.add_theme_font_size_override("font_size", 15)
		var picked := app.journal_pick == str(book.id) + "|" + date
		if picked:
			b.add_theme_stylebox_override("normal", LogUI.box(LogUI.GOLD, LogUI.PLUM, 4))
		# a logged day: first click previews it below (exercises + notes), the second opens it
		b.pressed.connect(func():
			if written.has(date) and not picked:
				app.journal_pick = str(book.id) + "|" + date
				app.open_book(book.id)
			else:
				app.journal_pick = ""
				app.open_training_day(book, date))
		grid.add_child(b)
	cv.add_child(grid)
	var in_month := written.keys().filter(func(d): return d.begins_with(app.journal_month)).size()
	cv.add_child(LogUI.label("%d workout%s this month - %d in total" % [in_month, "" if in_month == 1 else "s", written.size()], 14, LogUI.MUTED))
	var days := app.index.day_summaries(book)
	if app.journal_pick.begins_with(str(book.id) + "|"):
		var want := app.journal_pick.get_slice("|", 1)
		for pid in days:
			if str(days[pid].date) == want:
				cv.add_child(_day_card(app, book, want, days[pid], str(pid)))
	cv.add_child(LogExerciseScreen.week_card(app, true))
	var stats := LogUI.button("EXERCISES + CHARTS", "dark")
	stats.name = "JournalStats"
	stats.pressed.connect(func(): app.open_exercise(""))
	cv.add_child(stats)

	# Entries
	var list_panel := LogUI.panel(LogUI.PAPER, 0)
	list_panel.name = "JournalList"
	list_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if phone:   # (under the calendar: the rest of the height, else it had none)
		list_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		list_panel.custom_minimum_size.y = 160
	main.add_child(list_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_panel.add_child(scroll)
	var list := LogUI.vbox(0)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(LogUI.margin(list, 14, 10, 14, 10))
	list.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var shown := 0
	for e in book.pages:
		var sum := app.store.page_summary(book, e)
		if str(sum.first).is_empty() and str(sum.title) != today:
			continue
		var row := Button.new()
		row.focus_mode = Control.FOCUS_NONE
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		row.custom_minimum_size.y = 60
		var line := LogUI.box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0)
		line.border_width_bottom = 1
		line.border_color = Color(LogUI.BORDER, 0.45)
		row.add_theme_stylebox_override("normal", line)
		var hover := line.duplicate()
		hover.bg_color = Color(LogUI.PAPER_HI, 0.7)
		row.add_theme_stylebox_override("hover", hover)
		row.add_theme_stylebox_override("pressed", hover)
		var col := LogUI.vbox(2)
		col.set_anchors_preset(Control.PRESET_FULL_RECT)
		col.offset_left = 8
		col.offset_right = -8
		col.offset_top = 8
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sets := int(days.get(str(sum.id), {}).get("sets", 0))
		var what := str(sum.get("routine", "")) if not str(sum.get("routine", "")).is_empty() else str(sum.get("tag", ""))
		var t := LogUI.label("%s%s  -  %s" % [long_date(str(sum.title)), ("  ·  " + what) if not what.is_empty() else "", ("%d set%s" % [sets, "" if sets == 1 else "s"]) if sets > 0 else "planned"], 16, LogUI.HEADING)
		if not str(sum.conflict).is_empty():   # a sync conflict copy: say whose version it is
			t.text = "%s  ·  %s'S VERSION" % [long_date(str(sum.title)), str(sum.conflict).to_upper()]
			t.add_theme_color_override("font_color", LogUI.PLUM)
			t.name = "ConflictRow" 
		t.clip_text = true
		t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(t)
		var f := LogUI.label(str(sum.first) if not str(sum.first).is_empty() else "nothing yet today", 14, LogUI.MUTED)
		f.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		f.clip_text = true
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(f)
		var notes: Array = days.get(str(sum.id), {}).get("notes", [])
		if not notes.is_empty():
			row.custom_minimum_size.y = 84
			var nl := LogUI.label("“%s”" % notes[0] + ("  +%d" % (notes.size() - 1) if notes.size() > 1 else ""), 14, LogUI.PLUM)
			nl.name = "RowNote"
			nl.clip_text = true
			nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(nl)
		row.add_child(col)
		var id: String = e.id
		row.pressed.connect(func(): app.open_page(book.id, id))
		list.add_child(row)
		shown += 1
	if shown == 0:
		var none := LogUI.label("No workouts yet. TODAY%s starts one - or %s any day in the calendar to log it." % [LogUI.keys(" (Ctrl+N)"), "tap" if AppPhone.is_phone() else "click"], 16, LogUI.MUTED)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.custom_minimum_size.x = 120
		list.add_child(LogUI.margin(none, 6, 16, 6, 0))


## The previewed day: its exercises with their totals, then its "quoted notes", and OPEN.
static func _day_card(app: LogApp, book: Dictionary, date: String, day: Dictionary, pid: String = "") -> Control:
	var card := PanelContainer.new()
	card.name = "DayCard"
	card.add_theme_stylebox_override("panel", LogUI.pad_box(LogUI.PAPER_HI, LogUI.INK, 12, 10))
	var v := LogUI.vbox(6)
	card.add_child(v)
	var head := LogUI.hbox(8)
	var t := LogUI.px(short_date(date).to_upper(), 8, LogUI.HEADING)
	var cf := LogStore.conflict_of(str(app.store.page_entry(book, pid).get("file", "")))
	if not cf.is_empty():   # (a sync conflict copy of this day: both versions show, each opens itself)
		t.text += "  ·  %s'S VERSION" % str(cf.peer).to_upper()
		t.add_theme_color_override("font_color", LogUI.PLUM)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(t)
	var open := LogUI.button("OPEN", "dark")
	open.name = "DayOpen"
	open.pressed.connect(func():
		app.journal_pick = ""
		if not cf.is_empty():
			app.open_page(book.id, pid)
		else:
			app.open_training_day(book, date))
	head.add_child(open)
	v.add_child(head)
	for e in (day.lines as Array).slice(0, 8):
		var row := LogUI.hbox(8)
		var n := LogUI.label(str(e.name), 14, LogUI.TEXT)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.clip_text = true
		n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(n)
		row.add_child(LogUI.label(str(e.text), 13, LogUI.MUTED))
		v.add_child(row)
	if (day.lines as Array).size() > 8:
		v.add_child(LogUI.label("+%d more" % ((day.lines as Array).size() - 8), 13, LogUI.MUTED))
	for i in (day.notes as Array).size():
		var l := LogUI.label("“%s”" % day.notes[i], 14, LogUI.PLUM)
		l.name = "DayNote%d" % i
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 120
		v.add_child(l)
	return card
