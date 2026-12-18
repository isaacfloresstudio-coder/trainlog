extends SceneTree

## PROGRESS with real input: the static book (top shelf, can't be deleted), hard sets per muscle
## (full / half by weight, [Warm-up] excluded), the load index from pocketlog_core, names written
## differently still matched, NOT COUNTED -> ASSIGN, tendon baseline + caution, the body map, and
## weekly pages written once (your notes kept).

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
	var dir := OS.get_user_data_dir().path_join("progress_test_%d" % Time.get_ticks_usec())
	var s := LogStore.new(dir)
	s.load_all()
	var training := s.book_of_kind("journal")
	var today := Time.get_date_string_from_system()
	var monday := LogIndex.week_start(today)
	# five earlier weeks of light dips, then a big week of dips (tendon caution)
	for w in range(1, 6):
		var d := s.open_journal_day(training, LogIndex.add_days(monday, -7 * w))
		d.body = "Ring dip 2x5"
		s.save_page(training, d)
	var t := s.open_journal_day(training, today)
	t.body = "[Warm-up]\nPush-up 2x10\n\n[Push]\nRing dip 5x10 @ +10kg\nPistol squats 3x5 (2s hold)\nMy weird row 3x8"
	s.save_page(training, t)
	s.state["settings"] = {"bw_kg": 75.0, "style": "rings"}
	s.save_state()
	LogApp.root_override = dir
	app = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	root.size = Vector2i(1400, 900)
	await frames(5)

	# --- the book
	var titles: Array = app.store.books.map(func(b): return b.title)
	if titles.slice(0, 3) != ["Training", "Notes", "Progress"]:
		fail("top shelf: Training, Notes, Progress: %s" % [titles])
	if app.store.trash_book(app.store.find_book(LogStore.PROGRESS_ID)):
		fail("Progress can't be deleted")

	# --- numbers
	var a := LogBody.analyze(app.index, today, today)
	# ring_dip weights: triceps 1.0 / pecs 0.85 / front delt 0.7 / lats 0.45 ... -> 5 dips sets: triceps 5, pecs 5, front delt 2.5
	var dip: Dictionary = LogBody.profile("ring_dip").muscle_load
	var expect_tri := 0.0
	for m in ["triceps_brachii"]:
		expect_tri = 5.0 * (1.0 if float(dip[m]) >= 0.75 else (0.5 if float(dip[m]) >= 0.5 else 0.0))
	if not is_equal_approx(float(a.muscle_sets.get("triceps_brachii", 0.0)), expect_tri):
		fail("triceps hard sets from 5 dip sets (warm-up push-ups excluded): %s vs %s" % [a.muscle_sets.get("triceps_brachii"), expect_tri])
	if not is_equal_approx(float(a.muscle_sets.get("quadriceps", 0.0)), 3.0):
		fail("'Pistol squats' (plural) counts as Pistol Squat: quads 3 sets: %s" % a.muscle_sets.get("quadriceps"))
	if float(a.muscle_load.get("pectoralis_major", 0.0)) <= 0.0 or float(a.tendon_load.get("distal_triceps_tendon", 0.0)) <= 0.0:
		fail("the load index includes the warm-up and the dips: %s" % [a.muscle_load])
	if a.uncounted.keys() != ["My weird row"]:
		fail("your own exercise is NOT COUNTED: %s" % [a.uncounted])
	var tt := LogBody.tendon_trend(app.index, today)
	if not bool(tt.distal_triceps_tendon.caution) or float(tt.distal_triceps_tendon.ratio) < 1.5:
		fail("a big jump in dips flags the distal triceps tendon: %s" % tt.distal_triceps_tendon)

	# lever rows lift the whole body; ring rows (feet down) part of it; feet elevated more
	var share := func(name: String) -> float:
		var tb := app.store.book_of_kind("journal")
		var d := app.store.open_journal_day(tb, "2020-01-01")
		d.body = name + " 1x10"
		app.store.save_page(tb, d)
		app.index.invalidate()
		var r := LogBody.analyze(app.index, "2020-01-01", "2020-01-01")
		return float(r.muscle_load.get("latissimus_dorsi", 0.0))
	var lever: float = share.call("Lever Rows (L-Sit)")
	var ring: float = share.call("Ring row")
	var elevated: float = share.call("Ring row (feet elevated)")
	if not (lever > elevated and elevated > ring and ring > 0.0):
		fail("lat load: lever row > feet-elevated ring row > ring row: %s %s %s" % [lever, elevated, ring])
	app.store.trash_page(app.store.book_of_kind("journal"), str(app.store.journal_entry(app.store.book_of_kind("journal"), "2020-01-01").id))
	app.index.invalidate()

	# --- the audit: variations apply, serratus counts on ring pressing, glutes are secondary on pistols
	var wide := LogBody.adjusted(LogBody.profile("support"), LogBody.match_entry("RTO Support (Wide)"))
	if LogBody.match_entry("RTO Support (Wide)").get("name", "") != "Wide RTO Support" or float(wide.muscle_load.biceps_brachii) < 0.75 or float(wide.muscle_load.serratus_anterior) < 0.75:
		fail("RTO Support (Wide) gets the wide-RTO adjustment and full serratus credit: %s" % wide.muscle_load)
	if float(LogBody.profile("ring_push_up").muscle_load.serratus_anterior) < 0.75:
		fail("ring push-ups are a full serratus set")
	if float(LogBody.profile("single_leg_squat").muscle_load.gluteus_maximus) >= 0.75 or float(LogBody.profile("back_extension").muscle_load.gluteus_maximus) >= 0.75:
		fail("glutes are secondary on pistols and back extensions")
	if float(LogBody.profile("single_leg_squat").bodyweight_fraction) <= 0.0:
		fail("bodyweight leg work counts your body weight in the load index")

	# --- the screen: open from the shelf, body map tinted, ASSIGN by clicking
	app.show_shelf()
	await frames(3)
	if not await click_node("Spine_Progress"): return finish()
	app.shelf_open(LogStore.PROGRESS_ID)
	await frames(4)
	if app.screen != "book" or app.find_child("BodyMap", true, false) == null or app.find_child("Muscle_triceps_brachii", true, false) == null:
		return finish("Progress opens the live view with the body map and muscles")
	for group in ["muscle_time", "tendon_time"]:
		var toggle: Button = app.find_child("Toggle_" + group, true, false)
		var detail: Control = app.find_child("Detail_" + group, true, false)
		if toggle == null or detail == null or detail.visible:
			return finish("missing or expanded exposure section")
		toggle.button_pressed = true
		if not detail.visible or detail.get_child_count() == 0:
			return finish("empty exposure section")
		toggle.button_pressed = false
	var map: LogBodyMap = app.find_child("BodyMap", true, false)
	if LogBodyMap.value_of("Triceps", map.sets) <= 0.0 or LogBodyMap.tint(LogBodyMap.value_of("Triceps", map.sets)) == LogUI.PAPER_HI:
		fail("the body map tints the triceps")
	if not map._get_tooltip(Vector2((LogBodyMap.GRID.x + LogBodyMap.GAP + 3) * LogBodyMap.CELL, 14 * LogBodyMap.CELL)).begins_with("Triceps"):
		fail("hovering the back of the arm names the triceps")
	var row: Control = app.find_child("Tendon_distal_triceps_tendon", true, false)
	if row == null or not row.get_child(4).text == "worth easing in":
		fail("the tendon row says worth easing in")
	if not await click_node("Assign_My weird row"): return finish()
	var filt: LineEdit = app.find_child("AssignFilter", true, false)
	filt.grab_focus()
	await type_text("ring row")
	if not await click_node("Profile_ring_row"): return finish()
	await frames(3)
	if str(app.store.state.get("profiles", {}).get(LogParse.key_of("My weird row"), "")) != "ring_row" or app.find_child("NotCounted", true, false) != null:
		fail("ASSIGN saves the movement and the exercise is counted")
	if not await click_node("Window_28"): return finish()
	if app.progress_days != 28:
		fail("LAST 4 WEEKS switches the window")

	# --- weekly pages: one per finished week, written once, notes kept
	var pb := app.store.find_book(LogStore.PROGRESS_ID)
	if pb.pages.size() != 5:
		fail("one page per finished week with training (5): %d" % pb.pages.size())
	var wp := app.store.load_page(pb, str(pb.pages[0].id))
	if not str(wp.body).contains("[Muscles") or not str(wp.body).contains("[Your notes]"):
		fail("a weekly page has the analysis and a notes section")
	wp.body = str(wp.body) + "felt strong"
	app.store.save_page(pb, wp)
	LogBody.write_week_pages(app.index, today)
	if pb.pages.size() != 5 or not str(app.store.load_page(pb, str(pb.pages[0].id)).body).ends_with("felt strong"):
		fail("pages are written once - your notes stay")
	finish()


func finish(why: String = "") -> void:
	if not why.is_empty():
		fail(why)
	print("LOG_PROGRESS_FAIL" if failed else "LOG_PROGRESS_PASS")
	quit(1 if failed else 0)
