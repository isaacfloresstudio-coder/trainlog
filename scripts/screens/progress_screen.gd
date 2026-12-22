class_name LogProgressScreen
extends RefCounted

## PROGRESS (the static book on the top shelf). A live view of what your training did:
##   left   - the body map (hard sets per region) and the window's totals
##   right  - MUSCLES (hard sets, vs the window before, load index), TENDONS (load index vs the
##            4-week average, "worth easing in" at 1.5x+), NOT COUNTED (ASSIGN a profile), and
##            the WEEKLY PAGES (one written page per finished week - open one to add notes).
## Every number is recomputed from your training pages (LogBody); nothing here is typed in.

const WINDOWS := [[7, "LAST 7 DAYS"], [28, "LAST 4 WEEKS"]]
## Below this much room (window minus margins and sidebar) the body map goes above the tables in
## one column, the time window moves onto the page and the weeks are listed at the top.
const ONE_COLUMN := 940.0


static var _narrow := false   # (while building: rows use their narrow widths)


static func one_column(app: LogApp) -> bool:
	return AppPhone.is_phone() or app.content_width() < ONE_COLUMN


static func build(app: LogApp, root: VBoxContainer) -> void:
	var book := app.current_book()
	var today := Time.get_date_string_from_system()
	var new_pages := LogBody.write_week_pages(app.index, today)
	var days := int(app.progress_days)
	var chips := LogUI.hbox(6)
	for w in WINDOWS:
		var b := LogUI.button(str(w[1]), "gold" if days == int(w[0]) else "dark")
		b.name = "Window_%d" % w[0]
		var d: int = w[0]
		b.pressed.connect(func():
			app.progress_days = d
			app.open_book(book.id))
		chips.add_child(b)
	var settings := LogUI.button("EDIT", "dark")
	settings.name = "BookEdit"
	settings.tooltip_text = "Edit book: title, colour, note" + LogUI.keys(" (F2)")
	settings.pressed.connect(func(): app.book_dialog(book))
	# One column (phone, narrow window): the time window sits on the page (a top-bar overflow menu
	# can't hold a pair of chips).
	var narrow := one_column(app)
	_narrow = narrow
	root.add_child(app.top_bar([["SHELF", app.show_shelf], [str(book.title).to_upper()]],
		[settings] if narrow else [chips, settings]))

	var rep := LogBody.report(app.index, today, days)
	var now: Dictionary = rep.now
	var before: Dictionary = rep.before
	var per_week := float(days) / 7.0
	var weekly := func(d: Dictionary) -> Dictionary:
		var out := {}
		for k in d:
			out[k] = float(d[k]) / per_week
		return out
	var sets_wk: Dictionary = weekly.call(now.muscle_sets)
	var sets_before_wk: Dictionary = weekly.call(before.muscle_sets)

	var main := LogUI.hbox(14)
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(LogUI.margin(main, 14, 14, 14, 14))
	main.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Crossing the one-column width (window resized, sidebar toggled) lays the screen out again.
	LogUI.on_width(main, func(_w):
		if app.screen == "book" and app.book_id == LogStore.PROGRESS_ID and one_column(app) != narrow and app.overlay == null:
			app.open_book.call_deferred(LogStore.PROGRESS_ID))

	# --- left: body map + totals
	var left := LogUI.panel(LogUI.CARD, 14)
	left.name = "BodyCard"
	main.add_child(left)
	var lv := LogUI.vbox(10)
	left.add_child(lv)
	lv.add_child(LogUI.px("WORKING SETS PER WEEK" if days > 7 else "WORKING SETS", 8, LogUI.MUTED))
	var map := LogBodyMap.new()
	map.name = "BodyMap"
	map.set_data(sets_wk, weekly.call(now.muscle_load))
	lv.add_child(map)
	var legend := LogUI.hbox(4)
	for i in LogBodyMap.STEPS.size():
		var sw := Panel.new()
		sw.custom_minimum_size = Vector2(16, 12)
		sw.add_theme_stylebox_override("panel", LogUI.box(LogBodyMap.tint(LogBodyMap.STEPS[i]), LogUI.INK, 1))
		legend.add_child(sw)
		legend.add_child(LogUI.label(["<2", "2", "5", "10", "20+"][i], 12, LogUI.MUTED))
	lv.add_child(legend)
	var bw := app.index.bodyweight_on(today)
	var sum := LogUI.label("%d workout%s  ·  %d sets  ·  %s under load%s" % [now.workouts, "" if now.workouts == 1 else "s", now.sets,
		LogParse.format_time(roundi(now.seconds)), ("\nBodyweight " + LogParse.fmt_kg(bw, str(app.setting("units")))) if bw > 0.0 else "\nNo bodyweight yet - the load index assumes 70 kg"], 14, LogUI.TEXT)
	sum.name = "ProgressSummary"
	sum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sum.custom_minimum_size.x = 260
	lv.add_child(sum)
	var disc := LogUI.label(LogBody.phase_text(now) + "\n" + LogBody.DISCLAIMER + "\n" + LogBody.estimate_note(now), 12, LogUI.MUTED)
	disc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	disc.custom_minimum_size.x = 260
	lv.add_child(disc)

	# --- right: tables
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main.add_child(scroll)
	var col := LogUI.vbox(14)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(LogUI.margin(col, 0, 0, 16, 0))
	col.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if narrow:   # one column: the time window, the weeks, the body map, then the tables
		main.remove_child(left)
		col.add_child(left)
		col.add_child(chips)
		col.move_child(chips, 0)
		if not book.pages.is_empty():
			var weeks := _weeks_row(app, book)
			col.add_child(weeks)
			col.move_child(weeks, 1)
		sum.custom_minimum_size.x = 0
		disc.custom_minimum_size.x = 0
		if AppPhone.is_phone():
			col.get_parent().add_theme_constant_override("margin_right", 6)
			main.get_parent().add_theme_constant_override("margin_left", 6)
			main.get_parent().add_theme_constant_override("margin_right", 6)
	if new_pages > 0:   # (a note on the page, not a toast over the muscle list)
		var np := LogUI.label("%d new weekly page%s - %s" % [new_pages, "" if new_pages == 1 else "s", "in WEEKS above" if narrow else "under WEEKLY PAGES, and in the sidebar"], 14, LogUI.INK)
		np.name = "NewWeekPages"
		np.add_theme_stylebox_override("normal", LogUI.pad_box(LogUI.GOLD_LIGHT, LogUI.INK, 10, 6))
		np.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(np)
		col.move_child(np, 0)

	var unit := "per week" if days > 7 else ""
	var muscles := _section(col, "MUSCLES", "Working sets%s vs the %s before  ·  load index" % [(" " + unit) if not unit.is_empty() else "", "4 weeks" if days > 7 else "7 days"])
	muscles.name = "Muscles"
	var mrows := LogBody.rows(sets_wk, sets_before_wk)
	var top := 1.0
	for r in mrows:
		top = maxf(top, r[1])
	var i := 0
	for r in mrows:
		if r[1] <= 0.0 and r[2] <= 0.0:
			continue
		var d: float = r[1] - r[2]
		var change := "=" if absf(d) < 0.05 else ("▲ +%s" % LogBody.fmt_sets(d) if d > 0 else "▼ %s" % LogBody.fmt_sets(d))
		muscles.add_child(_row("Muscle_" + str(r[0]), LogBody.label(r[0]), r[1] / top, LogBody.fmt_sets(r[1]), change,
			"load " + LogBody.score_text(float(now.muscle_load.get(r[0], 0.0)) / per_week, now.muscle_time.get(r[0], {}).get("omitted", 0)), LogBodyMap.tint(r[1])))
		i += 1
	if i == 0:
		muscles.add_child(_empty("Nothing logged in this window."))

	var tendons := _section(col, "TENDONS", "Load index, last 7 days vs the weekly average of the 4 weeks before (compared once you have 2+ earlier weeks)")
	tendons.name = "Tendons"
	var trows: Array = (rep.tendons as Dictionary).keys()
	trows.sort_custom(func(a, b): return float(rep.tendons[a].week) > float(rep.tendons[b].week))
	var ttop := 1.0
	for t in trows:
		ttop = maxf(ttop, float(rep.tendons[t].week))
	for t in trows:
		var x: Dictionary = rep.tendons[t]
		if float(x.week) <= 0.0 and float(x.avg4) <= 0.0 and x.gaps == 0:
			continue
		var vs := LogBody.change_text(x)
		var row := _row("Tendon_" + str(t), LogBody.label(t), float(x.week) / ttop, LogBody.score_text(x.week, x.missing_now), vs,
			"worth easing in" if bool(x.caution) else "", Color("d9822b") if bool(x.caution) else LogUI.LEAF)
		if bool(x.caution):
			row.tooltip_text = "This tendon's load in the last 7 days is %s its weekly average over the 4 weeks before. Tendons adapt more slowly than muscle - a planning heuristic, not an injury prediction." % ("well above" if float(x.ratio) >= 0.0 else "new compared with")
		tendons.add_child(row)
	if trows.any(func(t): return rep.tendons[t].gaps > 0):
		var warning := LogUI.label("Partial data: some assisted working sets couldn't be scored. If they were in the 4 weeks before, that tendon's comparison is withheld; if only this week, its total is a minimum, and a caution it already reaches still shows.", 13, LogUI.MUTED)
		warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tendons.add_child(warning)
	if trows.is_empty():
		tendons.add_child(_empty("Nothing logged yet."))

	# exercises without a profile
	var unc: Dictionary = now.uncounted
	if not unc.is_empty():
		var nc := _section(col, "NOT COUNTED", "Your own exercises have no muscle profile yet - ASSIGN the movement it's most like")
		nc.name = "NotCounted"
		for n in unc:
			var row := LogUI.hbox(10)
			var l := LogUI.label("%s  ·  %d set%s" % [n, unc[n], "" if int(unc[n]) == 1 else "s"], 15, LogUI.TEXT)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(l)
			var assign := LogUI.button("ASSIGN", "dark")
			assign.name = "Assign_" + str(n)
			var nm: String = n
			assign.pressed.connect(func(): assign_dialog(app, nm))
			row.add_child(assign)
			nc.add_child(row)

	if not now.muscle_time.is_empty() or not now.tendon_time.is_empty():
		var exposure := _section(col, "EXERCISE TIME", "Last %d days including warm-ups. Each row shows time in exercises involving that tissue. Rows overlap. Effort coverage excludes warm-ups." % days)
		for group in ["muscle_time", "tendon_time"]:
			var table: Dictionary = now[group]
			if table.is_empty():
				continue
			var toggle := LogUI.button("MUSCLE TIME" if group == "muscle_time" else "TENDON TIME", "dark")
			toggle.name = "Toggle_" + group
			toggle.toggle_mode = true
			exposure.add_child(toggle)
			var detail := LogUI.vbox(5)
			detail.name = "Detail_" + group
			detail.visible = false
			exposure.add_child(detail)
			toggle.toggled.connect(detail.set_visible)
			var ids := table.keys()
			ids.sort()
			for id in ids:
				var text := LogUI.label(LogBody.label(id) + "\n" + LogBody.exposure_text(table[id]), 14, LogUI.TEXT)
				text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				detail.add_child(text)

	# weekly pages (one column: listed at the top instead)
	if narrow:
		return
	var wk := _section(col, "WEEKLY PAGES", "Written when a week ends, then left alone - open one to read it or add notes")
	wk.name = "WeeklyPages"
	for e in book.pages:
		var b := LogUI.button(str(e.file).get_basename().to_upper(), "paper")
		b.name = "WeekPage_" + str(e.file).get_basename()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var id: String = e.id
		b.pressed.connect(func(): app.open_page(book.id, id))
		wk.add_child(b)
	if book.pages.is_empty():
		wk.add_child(_empty("Your first page is written after your first full week of training."))


## One column: every weekly page as a short button (newest first), near the top of the screen -
## there's no sidebar to list them.
static func _weeks_row(app: LogApp, book: Dictionary) -> Control:
	var p := LogUI.panel(LogUI.PAPER, 10)
	p.name = "WeeksRow"
	var v := LogUI.vbox(6)
	p.add_child(v)
	v.add_child(LogUI.px("WEEKS", 8, LogUI.HEADING))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	v.add_child(flow)
	for e in book.pages:
		var monday := str(e.file).get_basename().trim_prefix("Week of ")
		var b := LogUI.button(LogJournal.short_date(monday).get_slice(", ", 1).to_upper() if monday.length() == 10 else monday.to_upper(), "paper")
		b.name = "WeekPage_" + str(e.file).get_basename()
		b.tooltip_text = str(e.file).get_basename()
		var id: String = e.id
		b.pressed.connect(func(): app.open_page(book.id, id))
		flow.add_child(b)
	return p


static func _section(col: VBoxContainer, title: String, sub: String) -> VBoxContainer:
	var p := LogUI.panel(LogUI.PAPER, 14)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(p)
	var v := LogUI.vbox(6)
	p.add_child(v)
	v.add_child(LogUI.px(title, 8, LogUI.HEADING))
	var s := LogUI.label(sub, 13, LogUI.MUTED)
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.custom_minimum_size.x = 200 if not AppPhone.is_phone() else 0
	v.add_child(s)
	return v


## name | bar | value | change | note
static func _row(node_name: String, label: String, frac: float, value: String, change: String, note: String, colour: Color) -> Control:
	var row := LogUI.hbox(10)
	row.name = node_name
	row.custom_minimum_size.y = 26
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var n := LogUI.label(label, 15, LogUI.TEXT)
	var phone := AppPhone.is_phone()
	n.custom_minimum_size.x = 112 if phone else (150 if _narrow else 170)
	n.clip_text = true
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(n)
	var track := Control.new()
	track.custom_minimum_size = Vector2(40 if phone else (60 if _narrow else 80), 14)
	track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.draw.connect(func():
		track.draw_rect(Rect2(Vector2.ZERO, track.size), Color(LogUI.BORDER, 0.35))
		var w := maxf(2.0, track.size.x * clampf(frac, 0.0, 1.0))
		track.draw_rect(Rect2(0, 0, w, track.size.y), LogUI.INK)
		track.draw_rect(Rect2(2, 2, maxf(0.0, w - 4), track.size.y - 4), colour))
	row.add_child(track)
	var v := LogUI.label(value, 15, LogUI.HEADING)
	v.custom_minimum_size.x = 56 if not phone else 36
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(v)
	var c := LogUI.label(change, 13, LogUI.MUTED)
	c.custom_minimum_size.x = 70 if phone else (88 if _narrow else 96)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(c)
	var nt := LogUI.label(note, 13, Color("b6452c") if note == "worth easing in" else LogUI.MUTED)
	nt.custom_minimum_size.x = 88 if _narrow else 100
	row.add_child(nt)
	if phone:   # the note moves into the name's tooltip-free colour cue: a caution tints the name
		nt.visible = false
		if note == "worth easing in":
			n.add_theme_color_override("font_color", Color("b6452c"))
	return row


static func _empty(t: String) -> Label:
	var l := LogUI.label(t, 14, LogUI.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 200 if not AppPhone.is_phone() else 0
	return l


## ASSIGN: pick the built-in movement your exercise is most like (filter by typing).
static func assign_dialog(app: LogApp, exercise: String) -> void:
	var v := app._overlay(560)
	v.add_child(LogUI.px("ASSIGN A MOVEMENT", 16))
	var hint := LogUI.label("\"%s\" will count toward the muscles and tendons of the movement you pick. You can change it any time." % exercise, 14, LogUI.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(hint)
	var q := LogUI.line_edit("", 16)
	q.name = "AssignFilter"
	q.placeholder_text = "type to filter - e.g. back ext, row, curl"
	v.add_child(q)
	var list := LogUI.vbox(4)
	list.name = "AssignList"
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.y = app.list_height(320)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.add_child(list)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var key := LogParse.key_of(exercise)
	var fill := func(text: String):
		for c in list.get_children():
			list.remove_child(c)
			c.queue_free()
		for p in LogBody.all_profiles():
			if not text.is_empty() and not str(p[1]).to_lower().contains(text.to_lower()):
				continue
			var prof := LogBody.profile(str(p[0]))
			var top: Array = (prof.get("muscle_load", {}) as Dictionary).keys().slice(0, 3).map(func(m): return LogBody.label(m))
			var b := LogUI.button("%s   ·   %s" % [p[1], ", ".join(top)], "paper")
			b.name = "Profile_" + str(p[0])
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.clip_text = true
			var id: String = p[0]
			b.pressed.connect(func():
				var prof_map: Dictionary = app.store.state.get("profiles", {})
				prof_map[key] = id
				app.store.state["profiles"] = prof_map
				app.store.save_state()
				app.close_overlay()
				app.flash("%s counts as %s" % [exercise, LogBody.label(id)])
				app.open_book(LogStore.PROGRESS_ID))
			list.add_child(b)
	q.text_changed.connect(fill)
	fill.call("")
	q.grab_focus.call_deferred()
