extends SceneTree

## Wi-Fi sync through the UI, with real taps (press/release pushed at a control's centre, checked
## to land on it): a PC TrainLog (its SyncHost on 127.0.0.1) and a phone TrainLog
## (AppPhone.simulate) in one process, each in its own SubViewport (1280x800 and 400x860), two
## temp libraries and their own pair files (LogSync.user_dir_override), under this run's APPDATA.
##   - PC: SETTINGS > SYNC WITH PHONE > PAIR A PHONE starts the host and shows the code; closing
##     Settings stops it again (nothing paired yet)
##   - phone: SYNC -> the PC is found on the Wi-Fi -> a wrong code is refused -> the right code
##     pairs -> the first-sync choice (USE THE PC'S LIBRARY suggested for a new phone) -> synced
##   - a training day edited on the phone while the PC has it open with unsaved edits: the PC
##     saves first, the day merges line by line, the PC's open page reloads with both
##   - a Notes page changed on both: the phone's conflict notice, OPEN the copy, its banner,
##     DELETE THIS ONE, and the copy leaves the PC at the next sync
##   - a training day that conflicts: both versions in the calendar, sets counted once
##   - 3.5: a new version landing on a page with unsaved edits becomes a conflict copy
##   - footers ("phone synced ...", "last synced ..."), FORGET on the PC, and the phone's plain
##     words when the PC is gone

const TIME_LIMIT_S := 110.0

var pc: LogApp
var phone: LogApp
var pc_vp: SubViewport
var phone_vp: SubViewport
var failed := false
var checks := 0
var elapsed := 0.0
var base := ""


func check(cond: bool, what: String) -> bool:
	checks += 1
	if not cond:
		failed = true
		push_error("FAIL: " + what)
		print("FAIL: ", what)
	return cond


func _initialize() -> void:
	run.call_deferred()


func _process(delta: float) -> bool:
	elapsed += delta
	if elapsed > TIME_LIMIT_S:
		print("FAIL: sync UI test timed out")
		quit(1)
	return false


func frames(n: int = 3) -> void:
	for i in n:
		await process_frame


func until(cond: Callable, seconds: float = 10.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while not cond.call():
		if Time.get_ticks_msec() - t0 > int(seconds * 1000.0):
			return false
		await process_frame
	return true


func node(app: LogApp, n: String) -> Node:
	return app.find_child(n, true, false)


## A real tap: scrolled into view, the pointer moved there (the control under it must be the
## target), then press + release.
func tap(app: LogApp, n: String) -> bool:
	var b: Control = node(app, n)
	if not check(b != null and b.is_visible_in_tree(), "visible %s" % n):
		return false
	var p := b.get_parent()
	while p != null:
		if p is ScrollContainer:
			(p as ScrollContainer).ensure_control_visible(b)
		p = p.get_parent()
	await frames(3)
	var vp := app.get_viewport()
	var at := b.get_global_rect().get_center()
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	vp.push_input(m, true)
	await process_frame
	var hit := vp.gui_get_hovered_control()
	if not check(hit != null and (hit == b or b.is_ancestor_of(hit)), "the tap on %s lands on it (got %s)" % [n, hit]):
		return false
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = at
		e.global_position = at
		vp.push_input(e, true)
		await process_frame
	await frames(3)
	return true


func type_into(app: LogApp, n: String, text: String) -> void:
	if not await tap(app, n):
		return
	var le: LineEdit = node(app, n)
	le.clear()
	for ch in text:
		for pressed in [true, false]:
			var k := InputEventKey.new()
			k.pressed = pressed
			k.unicode = ch.unicode_at(0)
			k.keycode = ch.unicode_at(0) as Key
			app.get_viewport().push_input(k, true)
		await process_frame
	await frames(2)


func flash_text(app: LogApp) -> String:
	var f := app.get_node_or_null("Flash")
	return str(f.text) if f != null else ""


## AppPhone.is_phone() is one switch for the whole process: it is on while the phone is driven
## and off while the PC is (the PC's screen is rebuilt in its own layout first).
func as_pc() -> void:
	AppPhone.simulate = false
	if pc.overlay == null:
		pc.rebuild()
	await frames(4)


func as_phone() -> void:
	AppPhone.simulate = true
	if phone.overlay == null:
		phone.rebuild()
	await frames(4)


func make_app(dir: String, user_dir: String, size: Vector2i, is_phone: bool) -> Array:
	AppPhone.simulate = is_phone
	LogSync.user_dir_override = user_dir
	LogApp.root_override = dir
	var vp := SubViewport.new()
	vp.size = size
	vp.gui_embed_subwindows = true
	root.add_child(vp)
	var app: LogApp = load("res://scenes/app.tscn").instantiate()
	vp.add_child(app)
	await frames(8)
	app.close_overlay()   # (a training day before today opens TODAY's START FROM: start on the shelf)
	app.show_shelf()
	await frames(4)
	return [app, vp]


func run() -> void:
	base = OS.get_user_data_dir().path_join("sync_ui_%d" % Time.get_ticks_usec())
	var pc_root := base.path_join("pc/Logbook")
	var phone_root := base.path_join("phone/Logbook")
	LogSync.bind_override = "127.0.0.1"
	LogSync.port_override = 0
	LogSync.discovery_port_override = 49000 + randi() % 800
	LogSync.discovery_targets = ["127.0.0.1"]
	# the PC's library: a training day and a Notes page
	var s := LogStore.new(pc_root)
	s.load_all()
	var tr := s.book_of_kind("journal")
	var d18 := s.open_journal_day(tr, "2026-12-18")
	d18.body = "[Pull]\nRing row  3x12\nRing pull-up  3x8\n\n[Legs]\nPistol squat  3x6/side\n"
	s.save_page(tr, d18)
	var notes := s.find_book(LogStore.SCRAPS_ID)
	var ideas := s.create_page(notes, "Ideas")
	ideas.body = "Try rings turned out\n"
	s.save_page(notes, ideas)
	s.state["style"] = "rings"
	s.state["settings"] = {"style": "rings", "units": "kg"}
	s.save_state()

	var made := await make_app(pc_root, base.path_join("pc_user"), Vector2i(1280, 800), false)
	pc = made[0]
	pc_vp = made[1]
	check(pc.sync.role == "host" and not pc.sync.host.is_running(), "PC: nothing paired, no host listening")
	check(node(pc, "SyncStatus") == null, "PC shelf footer: nothing about sync before pairing")

	# ---- PC: SETTINGS > PAIR A PHONE starts the host; closing Settings stops it again
	if not await tap(pc, "ShelfSettings"): return finish()
	if not await tap(pc, "SyncPairPhone"): return finish()
	check(pc.sync.host.is_running() and pc.sync.host.port > 0, "PAIR A PHONE starts the host")
	var code_l: Label = node(pc, "SyncCode")
	check(code_l != null and str(code_l.get_meta("code", "")).length() == 6, "the 6-digit code shows")
	check(node(pc, "SyncFirewallNote") != null and str(node(pc, "SyncFirewallNote").text).contains("private networks"), "the Windows firewall note")
	if not await tap(pc, "SettingsDone"): return finish()
	check(not pc.sync.host.is_running() and not pc.sync.pairing_open, "closing Settings ends pairing and the host stops")
	if not await tap(pc, "ShelfSettings"): return finish()
	if not await tap(pc, "SyncPairPhone"): return finish()
	var code := str((node(pc, "SyncCode") as Label).get_meta("code"))

	# ---- the phone: brand new library, SYNC -> pairing screen -> the PC is found
	made = await make_app(phone_root, base.path_join("phone_user"), Vector2i(400, 860), true)
	phone = made[0]
	phone_vp = made[1]
	check(phone.sync.role == "client", "phone: sync client")
	check(node(phone, "SyncStatus") == null, "phone shelf footer: nothing before pairing")
	var sync_btn: Button = node(phone, "ShelfSync")
	check(sync_btn != null and sync_btn.size.y >= 44.0, "phone SYNC is a 44 px target")
	if not await tap(phone, "ShelfSync"): return finish()
	check(node(phone, "SyncPair") != null, "first SYNC opens the pairing screen")
	check(await until(func(): return node(phone, "SyncHost0") != null, 6.0), "the PC is listed")
	check(node(phone, "SyncAddress") != null, "with a typed-address fallback")
	check(str((node(phone, "SyncHost0") as Button).text).begins_with("PC"), "listed by name")
	if not await tap(phone, "SyncHost0"): return finish()
	check(node(phone, "SyncCodeDialog") != null, "tapping the PC asks for the code")
	var wrong := "000000" if code != "000000" else "111111"
	await type_into(phone, "SyncCodeEdit", wrong)
	if not await tap(phone, "SyncCodeGo"): return finish()
	check(await until(func(): return node(phone, "SyncCodeError") != null and not str(node(phone, "SyncCodeError").text).is_empty(), 15.0), "a wrong code answers")
	var err := str(node(phone, "SyncCodeError").text)
	check(err.contains("isn't right") and err.contains("4 tries left"), "wrong code in plain words: %s" % err)
	await type_into(phone, "SyncCodeEdit", code)
	if not await tap(phone, "SyncCodeGo"): return finish()
	check(await until(func(): return node(phone, "SyncFirst") != null, 20.0), "paired -> the first-sync choice")
	check(phone.sync.peers().size() == 1 and pc.sync.peers().size() == 1, "both sides keep the pair")
	check(pc.sync.host.is_running() and pc.sync.keep_on(), "PC: keep sync on (default after the first pairing)")
	await frames(4)
	var take: Button = node(phone, "SyncModeTakeRemote")
	check(take != null and node(phone, "SyncModeGiveLocal") != null and node(phone, "SyncModeCombine") != null, "three choices")
	var heads: Array = take.find_children("*", "Label", true, false).map(func(l): return str(l.text))
	check(heads.any(func(t): return t.contains("SUGGESTED")), "a new phone: USE THE PC'S LIBRARY is suggested: %s" % [heads])
	for nm in ["SyncModeTakeRemote", "SyncModeGiveLocal", "SyncModeCombine", "SyncFirstGo"]:
		check((node(phone, nm) as Control).size.y >= 44.0, "%s is a 44 px target (%s)" % [nm, (node(phone, nm) as Control).size])
	if not await tap(phone, "SyncFirstGo"): return finish()
	check(await until(func(): return not phone.sync.busy and flash_text(phone).begins_with("SYNCED:"), 20.0), "first sync done: %s" % flash_text(phone))
	await frames(3)
	var ptr := phone.store.book_of_kind("journal")
	check(str(phone.store.load_page(ptr, str(d18.id)).get("body", "")) == d18.body, "the PC's workout is on the phone")
	check(DirAccess.dir_exists_absolute(phone_root.path_join(".backups")), "the phone's starter library was backed up first")
	check(node(phone, "SyncStatus") != null and str(node(phone, "SyncStatus").text) == "last synced just now", "phone footer: last synced just now (%s, %s)" % [node(phone, "SyncStatus").text if node(phone, "SyncStatus") != null else "none", phone.screen])
	check(pc.sync.peers()[0].has("last_sync"), "PC knows when the phone synced")

	# ---- the PC has the day open with unsaved edits; the phone edits the same day elsewhere
	await as_pc()
	if pc.overlay != null:
		if not await tap(pc, "SettingsDone"): return finish()
	pc.open_page(str(pc.store.book_of_kind("journal").id), str(d18.id))
	await frames(4)
	pc.editor.set_caret_line(5)
	pc.editor.set_caret_column(pc.editor.get_line(5).length())
	pc.editor.insert_text_at_caret("\nNordic curl  3x5")
	await frames(2)
	pc.save_timer.stop()   # (still unsaved when the phone syncs: request_started must save it)
	check(pc.dirty, "PC: unsaved edit on the open day")
	await as_phone()
	phone.open_page(str(ptr.id), str(d18.id))
	await frames(4)
	phone.editor.set_caret_line(2)
	phone.editor.set_caret_column(phone.editor.get_line(2).length())
	phone.editor.insert_text_at_caret("\nFront lever adv tuck  5x10s")
	await frames(2)
	phone.save_now()
	phone.back()
	phone.back()
	await frames(4)
	check(phone.screen == "shelf", "phone back on the shelf")
	if not await tap(phone, "ShelfSync"): return finish()
	check(await until(func(): return not phone.sync.busy and phone.overlay == null and flash_text(phone).begins_with("SYNCED:"), 20.0), "second sync: %s" % flash_text(phone))
	await frames(4)
	check(not pc.dirty, "PC saved its edit before answering")
	var pc_text := pc.editor.text if pc.editor != null else ""
	check(pc.screen == "page" and pc_text.contains("Front lever adv tuck") and pc_text.contains("Nordic curl"), "the PC's open page reloaded with both edits: %s" % JSON.stringify(pc_text))
	var ph := str(phone.store.load_page(phone.store.book_of_kind("journal"), str(d18.id)).body)
	check(ph.contains("Nordic curl") and ph.count("Ring row") == 1, "the phone got the PC's line, every set once")
	await as_pc()
	check(node(pc, "SyncStatus") == null, "(not on the shelf)")
	pc.show_shelf()
	await frames(3)
	check(node(pc, "SyncStatus") != null and str(node(pc, "SyncStatus").text) == "phone synced just now", "PC shelf footer: phone synced just now")

	# ---- a Notes page changed on both: conflict notice, OPEN the copy, DELETE THIS ONE
	pc.open_page(LogStore.SCRAPS_ID, str(ideas.id))
	await frames(3)
	pc.editor.text = ""
	pc.editor.insert_text_at_caret("PC version\n")
	await frames(2)
	pc.save_now()
	await as_phone()
	phone.open_page(LogStore.SCRAPS_ID, str(ideas.id))
	await frames(3)
	phone.editor.select_all()
	phone.editor.insert_text_at_caret("Phone version\n")
	await frames(2)
	phone.save_now()
	phone.show_shelf()
	await frames(3)
	if not await tap(phone, "ShelfSync"): return finish()
	check(await until(func(): return not phone.sync.busy and node(phone, "SyncResult") != null, 20.0), "a conflict shows the result")
	var notice := str(node(phone, "SyncNotice").text) if node(phone, "SyncNotice") != null else ""
	check(notice == "1 page changed on both. Both versions are kept: compare and delete the one you don't want.", "conflict notice: %s" % notice)
	check(flash_text(pc).begins_with("1 page changed on both"), "the PC says so too: %s" % flash_text(pc))
	check(str(pc.editor.text).strip_edges() == "Phone version" and not pc.dirty, "PC's open page reloaded (the original keeps the phone's text)")
	var pc_notes := pc.store.find_book(LogStore.SCRAPS_ID)
	check(pc_notes.pages.any(func(e): return not LogStore.conflict_of(str(e.file)).is_empty()), "the copy is a page of the PC's Notes")
	if not await tap(phone, "SyncConflict0"): return finish()
	check(phone.screen == "page" and node(phone, "ConflictBar") != null, "OPEN shows the copy with its banner")
	check(str(phone.editor.text).strip_edges() == "PC version", "the copy holds the PC's text")
	for nm in ["ConflictKeep", "ConflictDelete"]:
		check((node(phone, nm) as Control).size.y >= 44.0, "%s is a 44 px target" % nm)
	if not await tap(phone, "ConflictDelete"): return finish()
	check(phone.screen == "page" and str(phone.page.id) == str(ideas.id) and node(phone, "ConflictBar") == null, "DELETE THIS ONE: back on the original")
	check(not phone.store.find_book(LogStore.SCRAPS_ID).pages.any(func(e): return not LogStore.conflict_of(str(e.file)).is_empty()), "the phone's copy is gone")
	phone.show_shelf()
	await frames(3)
	if not await tap(phone, "ShelfSync"): return finish()
	check(await until(func(): return not phone.sync.busy and flash_text(phone).begins_with("SYNCED:"), 20.0), "sync after resolving: %s" % flash_text(phone))
	await frames(4)
	check(not pc.store.find_book(LogStore.SCRAPS_ID).pages.any(func(e): return not LogStore.conflict_of(str(e.file)).is_empty()), "the copy left the PC too")

	# ---- a training day that conflicts: both versions in the calendar, counted once
	await as_pc()
	var ptb := pc.store.book_of_kind("journal")
	var cd := pc.store.load_page(ptb, str(d18.id))
	cd.body = str(cd.body).replace("Ring row  3x12", "Ring row  3x10")
	pc.store.save_page(ptb, cd)
	pc.index.invalidate()
	var sets_before := int(pc.index.week_totals(LogIndex.week_start("2026-12-18")).sets)
	await as_phone()
	var phb := phone.store.book_of_kind("journal")
	var pd := phone.store.load_page(phb, str(d18.id))
	pd.body = str(pd.body).replace("Ring row  3x12", "Ring row  3x15")
	phone.store.save_page(phb, pd)
	if not await tap(phone, "ShelfSync"): return finish()
	check(await until(func(): return not phone.sync.busy and node(phone, "SyncResult") != null, 20.0), "a training day conflict")
	if node(phone, "SyncResultOk") != null:
		await tap(phone, "SyncResultOk")
	await as_pc()
	ptb = pc.store.book_of_kind("journal")
	var days := pc.index.day_summaries(ptb)
	var on18: Array = days.values().filter(func(d): return str(d.date) == "2026-12-18")
	check(on18.size() == 2, "both versions of Dec 18 are in the calendar's day list: %d" % on18.size())
	check(int(pc.index.week_totals(LogIndex.week_start("2026-12-18")).sets) == sets_before, "the copy's sets aren't counted twice (%d vs %d)" % [pc.index.week_totals(LogIndex.week_start("2026-12-18")).sets, sets_before])
	pc.journal_month = "2026-12"
	pc.open_book(str(ptb.id))
	await frames(4)
	var row: Label = node(pc, "ConflictRow")
	check(row != null and str(row.text).contains("PC'S VERSION"), "the Training list names the copy (it holds the PC's text): %s" % (row.text if row != null else "none"))

	# ---- 3.5: a new version lands on a page with unsaved edits -> the incoming one is a copy
	pc.open_page(LogStore.SCRAPS_ID, str(ideas.id))
	await frames(3)
	pc.editor.select_all()
	pc.editor.insert_text_at_caret("My unsaved PC words\n")
	await frames(2)
	pc.save_timer.stop()
	var rel := pc.open_page_rel()
	var incoming := LogStore.read_text(pc_root.path_join(rel)).replace("Phone version", "Arrived from the phone")
	LogStore.write_atomic(pc_root.path_join(rel), incoming)
	pc.sync._on_files_changed([rel])
	await frames(2)
	check(not pc.dirty and LogStore.read_text(pc_root.path_join(rel)).contains("My unsaved PC words"), "3.5: the unsaved edits stay on the page")
	var copies: Array = Array(DirAccess.get_files_at(pc_root.path_join("Notes"))).filter(func(f): return not LogStore.conflict_of(f).is_empty())
	check(copies.any(func(f): return LogStore.read_text(pc_root.path_join("Notes").path_join(f)).contains("Arrived from the phone")), "3.5: the incoming version is a conflict copy: %s" % [copies])
	check(await until(func(): return pc.store.find_book(LogStore.SCRAPS_ID).pages.size() >= 3, 5.0), "3.5: the copy is listed after the reload")
	check(str(pc.editor.text).contains("My unsaved PC words"), "3.5: the open page still shows the edits")

	# ---- FORGET on the PC: the host stops; the phone then says it can't find the PC
	pc.show_shelf()
	await frames(3)
	if not await tap(pc, "ShelfSettings"): return finish()
	check(node(pc, "SyncPeer0") != null and str(node(pc, "SyncPeer0").text).begins_with("Phone"), "PC lists the paired phone")
	check(node(pc, "SyncKeepOn") != null, "with the keep-sync-on toggle")
	if not await tap(pc, "SyncForget0"): return finish()
	check(pc.sync.peers().is_empty() and not pc.sync.host.is_running(), "FORGET: no phones, host stopped")
	check(node(pc, "SyncPeer0") == null, "the list updates")
	if not await tap(pc, "SettingsDone"): return finish()
	await frames(3)
	check(node(pc, "SyncStatus") == null, "PC footer: nothing once nothing is paired")
	await as_phone()
	phone.show_shelf()
	await frames(3)
	if not await tap(phone, "ShelfSync"): return finish()
	check(await until(func(): return not phone.sync.busy and node(phone, "SyncResult") != null, 25.0), "a failed sync shows a result")
	var why := str(node(phone, "SyncError").text) if node(phone, "SyncError") != null else ""
	check(why == "Can't find your PC. Is TrainLog open on it and on the same Wi-Fi?", "plain words: %s" % why)
	check(node(phone, "SyncRetry") != null, "TRY AGAIN offered")
	finish()


func finish(why: String = "") -> void:
	if not why.is_empty():
		check(false, why)
	for a in [pc, phone]:
		if a != null and a.sync != null and a.sync.host != null:
			a.sync.host.stop()
	print("sync ui: %d checks, %s" % [checks, "FAILED" if failed else "all passed"])
	if failed:
		print("libraries kept for a look: ", base)
	quit(1 if failed else 0)
