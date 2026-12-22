class_name LogExerciseScreen
extends RefCounted

## STATS. With an exercise: every session (newest first, click one to open that day on its line),
## the best set, and volume per week for the last 12 weeks as a pixel bar chart.
## Without one: every exercise you've logged (sessions, last done, best set) - click for its page.
## Reached from Ctrl+K (type an exercise, or "exercises"), LAST TIME's ALL SESSIONS, and the
## Training card's STATS.

const WEEKS := 12
## Below this much room the stats card goes under the list in one scrolling column (a 640 px
## window had lost the sets column to the 340 px card).
const ONE_COLUMN := 900.0


static func one_column(app: LogApp) -> bool:
	return AppPhone.is_phone() or app.content_width() < ONE_COLUMN


static func build(app: LogApp, root: VBoxContainer) -> void:
	var key := app.exercise_key
	var list := app.index.exercises()
	var ex: Dictionary = {}
	for x in list:
		if x.key == key:
			ex = x
	var csv := LogUI.button("EXPORT CSV", "dark")
	csv.name = "ExportCsv"
	csv.tooltip_text = "Every set you've logged, one row per set - for a spreadsheet"
	csv.pressed.connect(app.export_csv_dialog)
	var crumbs: Array = [["SHELF", app.show_shelf]]
	if ex.is_empty():
		crumbs.append(["EXERCISES"])
	else:
		crumbs.append(["EXERCISES", func(): app.open_exercise("")])
		crumbs.append([str(ex.name).to_upper()])
	root.add_child(app.top_bar(crumbs, [csv]))

	var main: BoxContainer = LogUI.hbox(16)
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var narrow := one_column(app)
	if narrow:
		# phone / narrow window: one column (the list, then the stats) in a single scroll
		main = LogUI.vbox(10)
		main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var outer := ScrollContainer.new()
		outer.name = "PhoneScroll"
		outer.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		outer.add_child(main)
		var m := 6 if AppPhone.is_phone() else 12
		root.add_child(LogUI.margin(outer, m, m, m, m))
		outer.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		root.add_child(LogUI.margin(main, 16, 16, 16, 16))
		main.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Crossing the one-column width (window resized) lays the screen out again.
	LogUI.on_width(main, func(_w):
		if app.screen == "exercise" and app.exercise_key == key and one_column(app) != narrow and app.overlay == null:
			(func():
				var via := app.exercise_via_list
				app.open_exercise(key)
				app.exercise_via_list = via).call_deferred())
	_one_col = narrow
	if ex.is_empty():
		_all(app, main, list)
	else:
		_one(app, main, ex)


static var _one_col := false   # (while building)
static var ladder_all := false # PROGRESSION shows every rung (else two either side of yours)


static func _paper(main: BoxContainer, title: String, sub: String) -> VBoxContainer:
	var p := LogUI.panel(LogUI.PAPER, 0)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_child(p)
	var col := LogUI.vbox(0)
	p.add_child(col)
	var head := LogUI.vbox(4)
	var t := LogUI.px(title, 16)
	t.name = "StatsTitle"
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(t)
	var s := LogUI.label(sub, 14, LogUI.MUTED)
	s.name = "StatsSub"
	s.clip_text = true
	head.add_child(s)
	col.add_child(LogUI.margin(head, 18, 14, 18, 10))
	var rule := ColorRect.new()
	rule.color = LogUI.BORDER
	rule.custom_minimum_size.y = 2
	col.add_child(rule)
	var rows := LogUI.vbox(0)
	rows.name = "StatsRows"
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _one_col:   # (the whole screen scrolls)
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		s.clip_text = false
		col.add_child(LogUI.margin(rows, 4, 4, 4, 8))
		return rows
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	scroll.add_child(LogUI.margin(rows, 10, 6, 10, 10))
	rows.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return rows


static func _row(name: String, cells: Array, action: Callable) -> Button:
	var b := Button.new()
	b.name = name
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size.y = 42 if not AppPhone.is_phone() else LogUI.TOUCH
	var line := LogUI.box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0)
	line.border_width_bottom = 1
	line.border_color = Color(LogUI.BORDER, 0.45)
	b.add_theme_stylebox_override("normal", line)
	var hover := line.duplicate()
	hover.bg_color = Color(LogUI.GOLD_LIGHT, 0.6)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	var h := LogUI.hbox(14)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 8
	h.offset_right = -8
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in cells:   # [text, size, colour, width (0 = expand), align right]
		var l := LogUI.label(str(c[0]), int(c[1]), c[2])
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size_flags_vertical = Control.SIZE_FILL
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if int(c[3]) == 0:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			l.custom_minimum_size.x = int(c[3])
		if c.size() > 4 and c[4]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(l)
	b.add_child(h)
	b.pressed.connect(action)
	return b


static func _all(app: LogApp, main: BoxContainer, list: Array) -> void:
	var n := list.size()
	var rows := _paper(main, "EXERCISES", "%d exercise%s logged  -  click one for every session and a 12-week chart" % [n, "" if n == 1 else "s"])
	if list.is_empty():
		var none := LogUI.label("Nothing logged yet. Write a workout in Training - every exercise you log shows up here.", 16, LogUI.MUTED)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rows.add_child(LogUI.margin(none, 8, 12, 8, 0))
	for x in list:
		var key: String = x.key
		var cells: Array = [
			[x.name, 16, LogUI.HEADING, 0],
			["%d session%s" % [x.sessions, "" if x.sessions == 1 else "s"], 14, LogUI.MUTED, 110, true],
			[LogJournal.short_date(str(x.last)), 14, LogUI.MUTED, 110, true],
			["★ " + str(x.best_text), 14, LogUI.TEXT, 190, true],
			[str(x.ratio.get("text", "")), 14, LogUI.HEADING, 90, true],
		]
		if AppPhone.is_phone():   # name and best only
			cells = [cells[0], ["★ " + str(x.best_text), 14, LogUI.TEXT, 150, true]]
		elif _one_col:   # narrow window: no ×BW column
			cells = cells.slice(0, 4)
		rows.add_child(_row("Ex_" + str(x.name), cells, func(): app.open_exercise(key)))
	var side := _week_card(app)
	main.add_child(side)
	var sv: VBoxContainer = side.get_child(0)
	sv.add_child(_bodyweight_box(app))
	var pl := _powerlifting_box(app)
	if pl != null:
		sv.add_child(pl)


static func _one(app: LogApp, main: BoxContainer, ex: Dictionary) -> void:
	var sessions := app.index.sessions(str(ex.key))
	var rows := _paper(main, str(ex.name).to_upper(), "%d session%s  -  since %s  -  click one to open that day" % [ex.sessions, "" if ex.sessions == 1 else "s", LogJournal.short_date(str(ex.first))])
	var best := LogIndex.best_of(sessions)
	# Each session vs the one before it - load first, then reps/seconds (like the page margin).
	var units := str(app.setting("units"))
	for i in sessions.size():
		sessions[i]["change"] = "" if i == sessions.size() - 1 else str(LogParse.compare(sessions[i], sessions[i + 1], [], units).text)
	var first_best := -1   # ★ BEST on the first time you did it (ties later are "=")
	for i in sessions.size():
		if sessions[i].best == best:
			first_best = i
	for si in sessions.size():
		var s: Dictionary = sessions[si]
		var is_best: bool = si == first_best
		var total := LogParse.total_text(s)
		var change := str(s.change)
		var bid: String = s.book_id
		var pid: String = s.page_id
		var key: String = ex.key
		var cells: Array = [
			[LogJournal.short_date(str(s.date)), 14, LogUI.MUTED, 110],
			[str(s.numbers), 16, LogUI.TEXT, 0],
			[total, 14, LogUI.HEADING, 130, true],
			["★ BEST" if is_best else change, 13, LogWorkoutEdit.MARK_COLOURS["best"] if is_best else LogUI.MUTED, 70, true],
		]
		if AppPhone.is_phone():   # date, numbers, change
			cells = [[cells[0][0], 13, LogUI.MUTED, 78], cells[1], [cells[3][0], 12, cells[3][2], 56, true]]
		var r := _row("Session_" + str(s.date), cells, func(): app.open_page_at_exercise(bid, pid, key))
		rows.add_child(r)

	var side := LogUI.panel(LogUI.CARD, 16)
	side.name = "StatsSide"
	side.custom_minimum_size.x = 340 if not _one_col else 0
	main.add_child(side)
	# The 12-week chart sits under the sessions (that column has the room; on the card its labels
	# were cut off at the bottom).
	var unit := "seconds" if str(ex.unit) == "s" else "reps"
	var cv := LogUI.vbox(8)
	cv.name = "ChartBox"
	cv.add_child(LogUI.px("LAST %d WEEKS" % WEEKS, 8, LogUI.MUTED))
	var weeks := app.index.weekly(str(ex.key), WEEKS, Time.get_date_string_from_system())
	cv.add_child(chart(weeks, "StatsChart"))
	var done := weeks.filter(func(w): return int(w.total) > 0).size()
	var cap := LogUI.label("Total %s per week (one-sided exercises count both sides)  ·  done in %d of the last %d weeks" % [unit, done, WEEKS], 13, LogUI.MUTED)
	cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cap.custom_minimum_size.x = 160
	cv.add_child(cap)
	rows.add_child(LogUI.margin(cv, 8, 18, 8, 8))
	var v := LogUI.vbox(10)
	side.add_child(v)
	v.add_child(LogUI.px("BEST SET", 8, LogUI.MUTED))
	var bl := LogUI.label("★ " + str(ex.best_text), 16, LogUI.INK)
	bl.name = "StatsBest"
	bl.add_theme_stylebox_override("normal", LogUI.pad_box(LogUI.GOLD_LIGHT, LogUI.INK, 10, 8))
	v.add_child(bl)
	var wunits := str(app.setting("units"))
	if first_best >= 0:
		var session: Dictionary = sessions[first_best]
		var group := LogBody.family(LogBody.profile_id(session, app.store.state.get("profiles", {})), str(session.name))
		if not group.is_empty():
			v.add_child(LogUI.label(group, 14, LogUI.HEADING))
		var moment := LogBody.reference_moment(session)
		if moment > 0:
			var ref := LogUI.label("Static reference ~%d Nm across both shoulders. Assumes standard proportions and no assistance." % roundi(moment), 13, LogUI.MUTED)
			ref.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(ref)
	var strength: PackedStringArray = []
	if not (ex.ratio as Dictionary).is_empty():
		strength.append(str(ex.ratio.text))
	if not (ex.e1rm as Dictionary).is_empty():
		strength.append(LogParse.e1rm_text(ex.e1rm, wunits))
	if not strength.is_empty():
		var sl := LogUI.label("  ·  ".join(strength), 16, LogUI.HEADING)
		sl.name = "StatsStrength"
		sl.tooltip_text = "×BW: your strongest set relative to your bodyweight that day (%s). e1RM: estimated one-rep max (Epley), from sets of 10 reps or fewer." % ("EFFECTIVE - estimates marked ≈" if app.index.ratio_mode() == "effective" else "EXACT")
		v.add_child(sl)
	elif app.index.bodyweight_on(Time.get_date_string_from_system()) <= 0.0 and str(ex.kind) != "skill":
		var hint := LogUI.label("Add your bodyweight (SETTINGS → PROFILE, or a \"Bodyweight 76kg\" line) to see strength vs bodyweight.", 13, LogUI.MUTED)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(hint)
	var comparison := app.index.personal_comparison(str(ex.key), Time.get_date_string_from_system())
	if not comparison.is_empty():
		v.add_child(LogUI.px("LATEST DAY / TOP SET", 8, LogUI.MUTED))
		var detail := LogUI.label(comparison_text(comparison, wunits), 13, LogUI.TEXT)
		detail.name = "PersonalComparison"
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(detail)
	var lad := ladder_box(app, ex)
	if lad != null:
		v.add_child(lad)
	# ×BW per session (last 12), when there is one
	var rs: Array = sessions.filter(func(x): return not (x.ratio as Dictionary).is_empty()).slice(0, 12)
	if rs.size() >= 2:
		rs.reverse()
		v.add_child(LogUI.px(("ADDED % BW" if str(rs[0].ratio.what) == "added" else "×BW") + " PER SESSION", 8, LogUI.MUTED))
		v.add_child(series_chart(rs.map(func(x): return {"value": float(x.ratio.value), "label": "%s: %s" % [LogJournal.short_date(str(x.date)), x.ratio.text]}), "StatsRatioChart"))


## A pixel bar chart: one ink-outlined bar per week, the current week gold.
static func chart(weeks: Array, name: String) -> Control:
	var top := 1
	for w in weeks:
		top = maxi(top, int(w.total))
	var box := LogUI.hbox(4)
	box.name = name
	box.custom_minimum_size.y = 120
	for i in weeks.size():
		var w: Dictionary = weeks[i]
		var col := LogUI.vbox(2)
		col.alignment = BoxContainer.ALIGNMENT_END
		col.size_flags_vertical = Control.SIZE_FILL
		var bar := Panel.new()
		bar.custom_minimum_size = Vector2(18, 4.0 if int(w.total) == 0 else maxf(8.0, 100.0 * int(w.total) / top))
		var colour := LogUI.GOLD if i == weeks.size() - 1 else LogUI.LEAF
		# empty weeks: a short stub so the gap reads as "nothing that week", not missing data
		bar.add_theme_stylebox_override("panel", LogUI.box(colour, LogUI.INK, 2) if int(w.total) > 0 else LogUI.box(LogUI.BORDER, LogUI.BORDER, 0))
		bar.tooltip_text = "Week of %s: %d (%d session%s)" % [LogJournal.short_date(str(w.week)), w.total, w.sessions, "" if w.sessions == 1 else "s"]
		bar.name = "Week_" + str(w.week)
		col.add_child(bar)
		box.add_child(col)
	var out := LogUI.vbox(4)
	out.add_child(box)
	var axis := LogUI.hbox(0)
	axis.add_child(LogUI.label(LogJournal.short_date(str(weeks[0].week)).get_slice(", ", 1), 12, LogUI.MUTED))
	axis.add_child(LogUI.spacer())
	axis.add_child(LogUI.label("this week", 12, LogUI.MUTED))
	out.add_child(axis)
	return out


## THIS WEEK vs LAST WEEK (every training book): sessions, sets, reps, time held.
static func week_card(app: LogApp, compact := false) -> Control:
	var today := Time.get_date_string_from_system()
	var this := app.index.week_totals(LogIndex.week_start(today))
	var last := app.index.week_totals(LogIndex.add_days(LogIndex.week_start(today), -7))
	var box := PanelContainer.new()
	box.name = "WeekSummary"
	box.add_theme_stylebox_override("panel", LogUI.pad_box(LogUI.CARD, LogUI.BORDER, 10, 8))
	var row := LogUI.hbox(14 if not compact else 10)
	box.add_child(row)
	var cell := func(label: String, now: int, before: int, fmt: Callable):
		var c := LogUI.vbox(3)
		c.add_child(LogUI.px(label, 8, LogUI.MUTED))
		var d := now - before
		var mark := "" if before == 0 and now == 0 else ("  ▲" if d > 0 else ("  ▼" if d < 0 else "  ="))
		var v := LogUI.px(str(fmt.call(now)) + mark, 8 if compact else 16, LogUI.HEADING)
		v.tooltip_text = "Last week: %s" % fmt.call(before)
		c.add_child(v)
		row.add_child(c)
	var plain := func(n: int) -> String: return str(n)
	cell.call("THIS WEEK", this.sessions, last.sessions, func(n): return "%d session%s" % [n, "" if n == 1 else "s"])
	cell.call("SETS", this.sets, last.sets, plain)
	if not compact:
		cell.call("REPS", this.reps, last.reps, plain)
	cell.call("HELD", this.seconds, last.seconds, func(n): return LogParse.format_time(n).replace(" s", "s"))
	return box


static func _week_card(app: LogApp) -> Control:
	var side := LogUI.panel(LogUI.CARD, 16)
	side.name = "StatsSide"
	side.custom_minimum_size.x = 340 if not _one_col else 0
	var v := LogUI.vbox(10)
	side.add_child(v)
	v.add_child(LogUI.px("THIS WEEK VS LAST", 8, LogUI.MUTED))
	var today := Time.get_date_string_from_system()
	for pair in [["THIS WEEK", LogIndex.week_start(today)], ["LAST WEEK", LogIndex.add_days(LogIndex.week_start(today), -7)]]:
		var t := app.index.week_totals(pair[1])
		v.add_child(LogUI.px(pair[0], 8, LogUI.HEADING))
		var l := LogUI.label("%d session%s  -  %d sets  -  %d reps  -  %s held" % [t.sessions, "" if t.sessions == 1 else "s", t.sets, t.reps, LogParse.format_time(t.seconds)], 14, LogUI.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.name = "Week_" + str(pair[0]).replace(" ", "_")
		v.add_child(l)
	var hint := LogUI.label("Weeks start on Monday. Reps and time held count both sides of one-sided exercises.", 13, LogUI.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(hint)
	return side


## PROGRESSION: the exercise's ladder (easiest first) - which rungs you've logged (with your best),
## the one you're looking at, and the next one up. Click a logged rung for its stats.
static func ladder_box(app: LogApp, ex: Dictionary) -> Control:
	var rungs := LogParse.ladder_of(str(ex.name))
	if rungs.is_empty():
		return null
	var mine := LogParse.lookup(str(ex.name))
	# your logged exercises per rung (you may write a rung several ways)
	var logged := {}
	for x in app.index.exercises():
		var hit := LogParse.lookup(str(x.name))
		if str(hit.get("ladder", "")) == str(mine.ladder):
			logged[str(hit.name)] = x
	var top_step := 0
	for r in rungs:
		if logged.has(str(r.name)):
			top_step = maxi(top_step, int(r.step))
	var v := LogUI.vbox(4)
	v.name = "Progression"
	v.add_child(LogUI.px("PROGRESSION  ·  " + str(mine.ladder).to_upper(), 8, LogUI.MUTED))
	# Two rungs either side of yours (and the next one up); SHOW ALL for the whole ladder.
	var at := 0
	for i in rungs.size():
		if rungs[i].name == mine.name:
			at = i
	var far: Array = []
	for r in rungs:
		var here: bool = r.name == mine.name
		var x: Dictionary = logged.get(str(r.name), {})
		var short := str(r.name).get_slice("(", 1).trim_suffix(")") if str(r.name).contains("(") else str(r.name)
		var status := ("★ " + str(x.best_text)) if not x.is_empty() else ("next" if int(r.step) == top_step + 1 else "")
		var b := Button.new()
		b.name = "Rung%d" % int(r.step)
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 30 if not AppPhone.is_phone() else LogUI.TOUCH
		b.disabled = x.is_empty() or here
		var fill := LogUI.GOLD_LIGHT if here else (LogUI.PAPER_HI if not x.is_empty() else Color(LogUI.PAPER, 0.5))
		for st in ["normal", "disabled"]:
			b.add_theme_stylebox_override(st, LogUI.box(fill, LogUI.INK if here else LogUI.BORDER, 2))
		b.add_theme_stylebox_override("hover", LogUI.box(LogUI.GOLD_LIGHT, LogUI.INK, 2))
		var row := LogUI.hbox(8)
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 8
		row.offset_right = -8
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var n := LogUI.label("%d. %s" % [r.step, short], 14, LogUI.INK if here else (LogUI.TEXT if not x.is_empty() else LogUI.MUTED))
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		n.size_flags_vertical = Control.SIZE_FILL
		row.add_child(n)
		var s := LogUI.label(status, 13, LogWorkoutEdit.MARK_COLOURS["best"] if status == "next" else LogUI.MUTED)
		s.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		s.size_flags_vertical = Control.SIZE_FILL
		row.add_child(s)
		for c in row.get_children():
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(row)
		if not x.is_empty():
			var k: String = x.key
			b.pressed.connect(func(): app.open_exercise(k))
		v.add_child(b)
		var i := rungs.find(r)
		if absi(i - at) > 2 and int(r.step) != top_step + 1:
			far.append(b)
			b.visible = ladder_all
	if not far.is_empty():
		var all := LogUI.button("SHOW ALL %d" % rungs.size() if not ladder_all else "SHOW FEWER", "dark")
		all.name = "LadderAll"
		all.pressed.connect(func():
			ladder_all = not ladder_all
			for b in far:
				b.visible = ladder_all
			all.text = "SHOW ALL %d" % rungs.size() if not ladder_all else "SHOW FEWER")
		v.add_child(all)
	if not str(mine.get("note", "")).is_empty():
		var note := LogUI.label(str(mine.note), 12, LogUI.MUTED)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.custom_minimum_size.x = 200
		v.add_child(note)
	return v


## A small bar chart of values (oldest -> newest), scaled from 85% of the lowest so changes show.
static func series_chart(points: Array, name: String, height := 70.0) -> Control:
	var box := LogUI.hbox(4)
	box.name = name
	box.custom_minimum_size.y = height
	var lo := INF
	var hi := -INF
	for p in points:
		lo = minf(lo, float(p.value))
		hi = maxf(hi, float(p.value))
	var base := lo * 0.85 if lo > 0.0 else lo
	for i in points.size():
		var p: Dictionary = points[i]
		var col := LogUI.vbox(0)
		col.alignment = BoxContainer.ALIGNMENT_END
		var bar := Panel.new()
		var f := 1.0 if hi <= base else (float(p.value) - base) / (hi - base)
		bar.custom_minimum_size = Vector2(14, maxf(6.0, (height - 6.0) * f))
		bar.add_theme_stylebox_override("panel", LogUI.box(LogUI.GOLD if i == points.size() - 1 else LogUI.LEAF, LogUI.INK, 2))
		bar.tooltip_text = str(p.label)
		col.add_child(bar)
		box.add_child(col)
	return box


## BODYWEIGHT: the latest weigh-in, its change, and the last 12 as a chart (or how to add one).
static func _bodyweight_box(app: LogApp) -> Control:
	var v := LogUI.vbox(6)
	v.name = "BodyweightBox"
	v.add_child(LogUI.px("BODYWEIGHT", 8, LogUI.MUTED))
	var units := str(app.setting("units"))
	var w: Array = app.index.weighins()
	var profile := float(app.setting("bw_kg"))
	if w.is_empty():
		var t := ("%s  (profile)" % LogParse.fmt_kg(profile, units)) if profile > 0.0 else "Not set"
		v.add_child(LogUI.label(t, 16, LogUI.HEADING))
		var hint := LogUI.label("Write \"Bodyweight 76.4kg\" on a training day to log a weigh-in" + ("" if profile > 0.0 else ", or set it in SETTINGS → PROFILE") + ".", 13, LogUI.MUTED)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(hint)
		return v
	var last: Dictionary = w[w.size() - 1]
	var change := ""
	if w.size() > 1:
		var d := float(last.kg) - float(w[w.size() - 2].kg)
		change = "  =" if absf(d) < 0.05 else ("  ▲ +" if d > 0 else "  ▼ -") + LogParse.fmt_kg(absf(d), units)
	var l := LogUI.label("%s%s   %s" % [LogParse.fmt_kg(float(last.kg), units), change, LogJournal.short_date(str(last.date))], 16, LogUI.HEADING)
	l.name = "BodyweightLatest"
	v.add_child(l)
	if w.size() >= 2:
		v.add_child(series_chart(w.slice(-12).map(func(x): return {"value": float(x.kg), "label": "%s: %s" % [LogJournal.short_date(str(x.date)), LogParse.fmt_kg(float(x.kg), units)]}), "BodyweightChart", 50.0))
	return v


## POWERLIFTING: heaviest squat / bench / deadlift, their total and DOTS; e1RMs beside them.
static func _powerlifting_box(app: LogApp) -> Control:
	var pl: Dictionary = app.index.powerlifting()
	if pl.is_empty():
		return null
	var units := str(app.setting("units"))
	var v := LogUI.vbox(6)
	v.name = "PowerliftingBox"
	v.add_child(LogUI.px("POWERLIFTING", 8, LogUI.MUTED))
	for lift in [["squat", "SQUAT"], ["bench", "BENCH"], ["deadlift", "DEADLIFT"]]:
		var x: Dictionary = pl.get(lift[0], {})
		var row := LogUI.hbox(8)
		var n := LogUI.label(lift[1].capitalize(), 14, LogUI.TEXT)
		n.custom_minimum_size.x = 90
		row.add_child(n)
		var val := LogUI.label("-" if x.is_empty() else LogParse.fmt_kg(float(x.heaviest), units), 14, LogUI.HEADING)
		val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(val)
		if not x.is_empty() and float(x.e1rm) > 0.0:
			row.add_child(LogUI.label("e1RM " + LogParse.fmt_kg(float(x.e1rm), units), 13, LogUI.MUTED))
		v.add_child(row)
	if float(pl.total) > 0.0:
		var t := "Total %s" % LogParse.fmt_kg(float(pl.total), units)
		if float(pl.dots) > 0.0:
			t += "  ·  %.1f DOTS" % pl.dots
		var tl := LogUI.label(t, 16, LogUI.INK)
		tl.name = "PowerliftingTotal"
		tl.add_theme_stylebox_override("normal", LogUI.pad_box(LogUI.GOLD_LIGHT, LogUI.INK, 8, 6))
		v.add_child(tl)
		var note := "Heaviest weight you've lifted in each, any reps (gym bests, not a meet)."
		if float(pl.est_total) > 0.0:
			note += " From e1RMs: %s%s." % [LogParse.fmt_kg(float(pl.est_total), units), ("  ·  %.1f DOTS" % pl.est_dots) if float(pl.est_dots) > 0.0 else ""]
		if float(pl.dots) <= 0.0:
			note += " DOTS needs your bodyweight and sex (SETTINGS → PROFILE)."
		var nl := LogUI.label(note, 13, LogUI.MUTED)
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(nl)
	return v


static func comparison_text(result: Dictionary, units: String) -> String:
	var x: Dictionary = result.current
	var prev: Dictionary = result.prior
	var effort := "Effort unlogged"
	if x.rpe > 0:
		effort = "RPE %s" % x.rpe
	elif x.rir >= 0:
		effort = "RIR %d" % x.rir
	var metric := "Hold" if x.held else ("External load" if x.external else "Est. resistance")
	var value := "%ds" % x.value if x.held else LogParse.fmt_kg(x.value, units)
	var parts: PackedStringArray = [str(x.date), "%s %s" % [metric, value]]
	if not x.held:
		parts.append("%d rep%s" % [x.reps, "" if x.reps == 1 else "s"])
	if x.per_side:
		parts.append("per side")
	if x.pause > 0:
		parts.append("%ds pause" % x.pause)
	if not x.tempo.is_empty():
		parts.append("t" + str(x.tempo))
	if not x.external:
		parts.append("BW " + LogParse.fmt_kg(x.bw, units))
	if x.kg > 0 and (x.held or not x.external):
		parts.append("Load " + LogParse.fmt_kg(x.kg, units))
	parts.append(effort)
	var summary := " / ".join(parts)
	if prev.is_empty():
		return summary + "\nNo matching earlier set."
	var previous := "%ds" % prev.value if x.held else LogParse.fmt_kg(prev.value, units)
	if not x.external and not x.held:
		previous += ", BW " + LogParse.fmt_kg(prev.bw, units)
	return summary + "\n%.1f%% of prior matched best (%s on %s)" % [100.0 * x.value / prev.value, previous, prev.date]
