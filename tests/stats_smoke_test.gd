extends SceneTree

## Stats with real input: week totals (this week vs last), the exercise list, one exercise's
## sessions + 12-week chart, Ctrl+K into an exercise, a session row opens that day on the line,
## LAST TIME's ALL SESSIONS, Esc paths back, and the CSV export (one row per set).

var app: LogApp
var failed := false


func fail(what: String) -> void:
	failed = true
	push_error("FAIL: " + what)
	print("FAIL: ", what)


func _initialize() -> void:
	run.call_deferred()


func frames(n: int = 3) -> void:
	for i in n:
		await process_frame


func click_node(n: String) -> bool:
	var b: Control = app.find_child(n, true, false)
	if b == null or not b.is_visible_in_tree():
		fail("no visible %s" % n)
		return false
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = b.get_global_rect().get_center()
		e.global_position = e.position
		root.push_input(e, true)
		await process_frame
	await frames(3)
	return true


func key(code: int, ctrl := false) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.ctrl_pressed = ctrl
		e.pressed = pressed
		root.push_input(e)
	await frames(3)


func type_text(text: String) -> void:
	for ch in text:
		var e := InputEventKey.new()
		e.unicode = ch.unicode_at(0)
		e.keycode = ch.to_upper().unicode_at(0) if ch != " " else KEY_SPACE
		e.pressed = true
		root.push_input(e)
		var up := e.duplicate()
		up.pressed = false
		up.unicode = 0
		root.push_input(up)
		await process_frame
	await frames(2)


func run() -> void:
	var dir := OS.get_user_data_dir().path_join("stats_test_%d" % Time.get_ticks_usec())
	var s := LogStore.new(dir)
	s.load_all()
	var training: Dictionary = s.books.filter(func(b): return str(b.kind) == "journal")[0]
	var today := Time.get_date_string_from_system()
	var monday := LogIndex.week_start(today)
	var last_monday := LogIndex.add_days(monday, -7)
	var days := [
		[LogIndex.add_days(last_monday, 1), "[Pull]\nRing row  3x10 @ +10kg\nL-sit  10s, 10s\n- felt slow", "Pull, heavy"],
		[LogIndex.add_days(last_monday, 3), "Ring row  3x12 @ +10kg\nPistol squat  3x5/side\nBack squat  5x5 @ 185lb", ""],
		[monday, "Ring row  3x12 @ +12.5kg \"grip slipped on set 3\"\nL-sit  12s, 12s, 11f\n\"Felt strong today\"", ""],
	]
	var ids: Array = []
	for d in days:
		var p := s.open_journal_day(training, d[0])
		p.body = d[1]
		if not str(d[2]).is_empty():
			p["routine"] = d[2]
		s.save_page(training, p)
		ids.append(str(p.id))
	s.state.recent = []
	s.state.last_book = ""
	s.save_state()
	LogApp.root_override = dir
	app = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	root.size = Vector2i(1400, 860)
	await frames(5)

	# --- the numbers
	var tw := app.index.week_totals(monday)
	if tw.sessions != 1 or tw.sets != 6 or tw.reps != 36 or tw.seconds != 35:
		fail("this week: 1 session, 6 sets, 36 reps, 35 s: %s" % tw)
	var lw := app.index.week_totals(last_monday)
	if lw.sessions != 2 or lw.sets != 16 or lw.reps != 30 + 36 + 30 + 25 or lw.seconds != 20:
		fail("last week: 2 sessions, 16 sets, 121 reps (pistols both sides), 20 s: %s" % lw)
	var wk := app.index.weekly(LogParse.key_of("Ring row"), 12, today)
	if wk.size() != 12 or wk[11].total != 36 or wk[10].total != 66 or wk[10].sessions != 2:
		fail("Ring row per week: last two weeks 66 (2 sessions) then 36: %s" % [wk.slice(10)])
	var exs := app.index.exercises()
	var rr: Dictionary = exs.filter(func(x): return x.name == "Ring row")[0] if exs.any(func(x): return x.name == "Ring row") else {}
	if rr.get("sessions", 0) != 3 or rr.get("best_text", "") != "12 reps @ +12.5kg":
		fail("exercise list: Ring row, 3 sessions, best 12 reps @ +12.5kg: %s" % rr)

	# --- the calendar: week summary + stats button (one place each; not on the shelf card)
	app.shelf_select(training.id)
	await frames(2)
	if app.find_child("WeekSummary", true, false) != null or app.find_child("CardStats", true, false) != null:
		fail("the shelf card doesn't repeat the week summary / stats button")
	app.open_book(training.id)
	await frames(3)
	if app.find_child("WeekSummary", true, false) == null:
		fail("the Training calendar shows this week vs last")
	if not await click_node("JournalStats"): return finish()
	if app.screen != "exercise" or app.exercise_key != "":
		return finish("EXERCISES + CHARTS opens the list")
	if app.find_child("Ex_Ring row", true, false) == null or app.find_child("Ex_Back squat", true, false) == null:
		fail("the list has every exercise")
	if not await click_node("Ex_Ring row"): return finish()
	var title: Label = app.find_child("StatsTitle", true, false)
	if title == null or title.text != "RING ROW":
		return finish("a row opens that exercise")
	if app.find_children("Session_*", "Button", true, false).size() != 3:
		fail("all 3 Ring row sessions are listed")
	await key(KEY_ESCAPE)
	if app.screen != "exercise" or app.exercise_key != "":
		fail("Esc from an exercise goes back to the list")
	await key(KEY_ESCAPE)
	if app.screen != "book":
		fail("Esc from the list goes back to the calendar (%s)" % app.screen)
	app.show_shelf()
	await frames(2)

	# --- Ctrl+K: type an exercise, Enter -> its stats
	await key(KEY_K, true)
	await type_text("ring r")
	await key(KEY_ENTER)
	if app.screen != "exercise" or app.exercise_key != LogParse.key_of("Ring row"):
		fail("Ctrl+K 'ring r' Enter opens Ring row's stats (%s, %s)" % [app.screen, app.exercise_key])
	# a session row opens that day, caret on the line
	if not await click_node("Session_" + LogIndex.add_days(last_monday, 3)): return finish()
	if app.screen != "page" or str(app.page.id) != ids[1] or app.editor.get_caret_line() != 0:
		fail("a session row opens that day on the Ring row line (%s, line %d)" % [app.page.get("title", ""), app.editor.get_caret_line() if app.editor != null else -1])
	# LAST TIME -> ALL SESSIONS + CHART, Esc comes back to the page
	app.open_page(training.id, ids[2])
	await frames(3)
	app.editor.set_caret_line(0)
	await frames(2)
	if not await click_node("LastMore"): return finish()
	if app.screen != "exercise" or app.find_child("StatsChart", true, false) == null:
		fail("ALL SESSIONS + CHART opens the stats with the chart")
	await key(KEY_ESCAPE)
	if app.screen != "page" or str(app.page.id) != ids[2]:
		fail("Esc goes back to the page you came from")

	# --- notes on the calendar: first click on a logged day previews it, the second opens it
	app.journal_pick = ""
	app.open_book(training.id)
	await frames(3)
	var rn: Label = app.find_child("RowNote", true, false)
	if rn == null or not rn.text.contains("Ring row: grip slipped on set 3") or not rn.text.contains("+1"):
		fail("the workout list shows the first note (+1 more): %s" % (rn.text if rn != null else "none"))
	if monday.left(7) == app.journal_month:
		if not await click_node("Day_" + monday): return finish()
		if app.screen != "book" or app.find_child("DayCard", true, false) == null:
			return finish("first click on a logged day previews it (screen %s)" % app.screen)
		var notes := app.find_children("DayNote*", "Label", true, false).map(func(l): return l.text)
		if notes != ["“Ring row: grip slipped on set 3”", "“Felt strong today”"]:
			fail("the preview shows the day's notes: %s" % [notes])
		if not await click_node("Day_" + monday): return finish()
		if app.screen != "page" or str(app.page.id) != ids[2]:
			fail("a second click opens the day")
		app.open_book(training.id)
		await frames(2)
		if not await click_node("Day_" + monday): return finish()
		if not await click_node("DayOpen"): return finish()
		if app.screen != "page" or str(app.page.id) != ids[2]:
			fail("OPEN on the preview opens the day")

	# --- CSV
	var csv_path := dir.path_join("sets.csv")
	if not app.export_csv(csv_path):
		return finish("CSV export writes")
	var lines := Array(LogStore.read_text(csv_path).strip_edges().split("\n"))
	if lines[0] != "date,book,routine,exercise,set,value,unit,failed,load_kg,load,hold_s,tempo,per_side,rest_s,rpe,bodyweight_kg,x_bw,e1rm_kg":
		fail("CSV header: %s" % lines[0])
	if lines.size() != 1 + 6 + 16:
		fail("one row per set (22): %d" % (lines.size() - 1))
	if not lines.has("%s,Training,\"Pull, heavy\",Ring row,1,10,reps,,10,+10kg,,,,,,,," % LogIndex.add_days(last_monday, 1)):
		fail("a row, with the routine quoted: %s" % lines[1])
	if not lines.has("%s,Training,,Back squat,1,5,reps,,83.91,185lb,,,,,,,,97.9" % LogIndex.add_days(last_monday, 3)):
		fail("lb load converted to kg in load_kg: %s" % [lines.filter(func(l): return l.contains("Back squat"))])
	if not lines.has("%s,Training,,L-sit,3,11,seconds,yes,,,,,,,,,," % monday):
		fail("failed set and seconds: %s" % [lines.filter(func(l): return l.contains("L-sit"))])
	finish()


func finish(why: String = "") -> void:
	if not why.is_empty():
		fail(why)
	print("LOG_STATS_FAIL" if failed else "LOG_STATS_PASS")
	quit(1 if failed else 0)
