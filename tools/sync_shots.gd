extends SceneTree

## Screenshots of the Wi-Fi sync screens (docs/SYNC.md section 5), never touching real data:
## a temp library and temp pair files under this run's user dir (run it with APPDATA pointed at a
## temp folder), sync only on 127.0.0.1.
##   PC:    godot --path . -s res://tools/sync_shots.gd -- --which=pc --out=<dir> --ui-scale=1 --size=1280x800
##   phone: godot --path . -s res://tools/sync_shots.gd -- --which=phone --out=<dir> --phone --ui-scale=1 --size=400x860
## Writes <out>/<which>_<screen>[_<scale>x].png.

var app: LogApp
var out := ""
var which := "pc"
var tag := ""
var base := ""
var lib := ""


func _initialize() -> void:
	run.call_deferred()


func frames(n: int = 4) -> void:
	for i in n:
		await process_frame


func shot(name: String) -> void:
	await frames(8)
	await create_timer(0.4).timeout
	var path := out.path_join("%s_%s%s.png" % [which, name, tag])
	root.get_texture().get_image().save_png(path)
	print("SHOT ", path)


func scroll_to(n: String) -> void:
	var sec: Control = app.overlay.find_child(n, true, false)
	var sc: ScrollContainer = app.overlay.find_children("*", "ScrollContainer", true, false)[0]
	await frames(4)
	sc.scroll_vertical = int(sec.get_global_rect().position.y - sc.get_global_rect().position.y) + sc.scroll_vertical - 8


func seed_library() -> void:
	var s := LogStore.new(lib)
	s.load_all()
	var tr := s.book_of_kind("journal")
	var today := Time.get_date_string_from_system()
	for i in 3:
		var day := LogIndex.add_days(today, -1 - 2 * i)
		var p := s.open_journal_day(tr, day)
		p.body = "[Pull]\nRing row  3x12 @ +10kg\nRing pull-up  3x8\n\n[Legs]\nPistol squat  3x6/side\n"
		s.save_page(tr, p)
	var notes := s.find_book(LogStore.SCRAPS_ID)
	var ideas := s.create_page(notes, "Ideas")
	ideas.body = "Try rings turned out\nAnd false grip on rows\n"
	s.save_page(notes, ideas)
	s.state["style"] = "rings"
	s.state["settings"] = {"style": "rings"}
	s.save_state()
	# conflict copies, as a sync leaves them
	var ad := SyncAdapterTrainLog.new()
	var peer := "Phone" if which == "pc" else "PC"
	var nrel := "Notes/Ideas.md"
	var ncopy := LogSync.conflict_name(lib, nrel, peer)
	SyncManifest.write_bytes_atomic(lib.path_join(ncopy), ad.conflict_copy_bytes(nrel, LogStore.read_text(lib.path_join(nrel)).replace("And false grip on rows", "Ring dips on the bar\nFalse grip rows next week").to_utf8_buffer()))
	ad.register_conflict_copy(lib, ncopy, nrel)
	var day1 := LogIndex.add_days(today, -1)
	var trel := "Training/%s.md" % day1
	var tcopy := LogSync.conflict_name(lib, trel, peer)
	SyncManifest.write_bytes_atomic(lib.path_join(tcopy), ad.conflict_copy_bytes(trel, LogStore.read_text(lib.path_join(trel)).replace("3x12 @ +10kg", "3x10 @ +15kg").to_utf8_buffer()))
	ad.register_conflict_copy(lib, tcopy, trel)


func pair_file(role: String, name: String) -> void:
	var p := SyncPairing.new(base.path_join("user/sync_pairs.json"), base.path_join("user/sync_device.json"), "PC" if which == "pc" else "Phone")
	var two_min := Time.get_datetime_string_from_unix_time(int(Time.get_unix_time_from_datetime_string(Time.get_datetime_string_from_system())) - 125)
	p.save_pair(SyncPairing.new_uuid(), {"secret": SyncPairing.random_hex(32), "name": name, "app": "trainlog", "role": role,
		"last_ip": "127.0.0.1", "port": 1, "paired_at": two_min, "last_sync": two_min})


func start_app() -> void:
	if app != null:
		app.queue_free()
		await frames(2)
	LogApp.root_override = lib
	app = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	await frames(8)
	app.close_overlay()
	app.show_shelf()
	await frames(4)


func run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--which="):
			which = a.trim_prefix("--which=")
		elif a.begins_with("--ui-scale=") and a.trim_prefix("--ui-scale=").to_float() != 1.0:
			tag = "_%sx" % a.trim_prefix("--ui-scale=")
	DirAccess.make_dir_recursive_absolute(out)
	base = OS.get_user_data_dir().path_join("sync_shots_%d" % Time.get_ticks_usec())
	lib = base.path_join("Logbook")
	LogSync.user_dir_override = base.path_join("user")
	LogSync.bind_override = "127.0.0.1"
	LogSync.port_override = 0
	LogSync.discovery_port_override = 48100 + randi() % 800
	LogSync.discovery_targets = ["127.0.0.1"]
	seed_library()
	if which == "pc":
		await start_app()
		app.settings_dialog()
		await scroll_to("SyncSection")
		await shot("settings_unpaired")
		app.find_child("SyncPairPhone", true, false).pressed.emit()
		await frames(4)
		await scroll_to("SyncSection")
		await shot("pairing_code")
		app.close_overlay()
		pair_file("client", "Phone")
		await start_app()
		await shot("shelf_footer")
		app.settings_dialog()
		await scroll_to("SyncSection")
		await shot("settings_paired")
		app.close_overlay()
		var notes := app.store.find_book(LogStore.SCRAPS_ID)
		for e in notes.pages:
			if not LogStore.conflict_of(str(e.file)).is_empty():
				app.open_page(str(notes.id), str(e.id))
		await shot("conflict_page")
		var tr := app.store.book_of_kind("journal")
		app.journal_pick = str(tr.id) + "|" + LogIndex.add_days(Time.get_date_string_from_system(), -1)
		app.open_book(str(tr.id))
		await shot("training_conflict")
		app.flash("Paired with Phone. Tap SYNC on the phone any time TrainLog is open here.", 6.0)
		await shot("toast_paired")
	else:
		# a PC to find: a bare host on 127.0.0.1
		var pc_lib := base.path_join("pc/Logbook")
		LogStore.new(pc_lib).load_all()
		var host := SyncHost.new()
		host.discovery_port = LogSync.discovery_port_override
		root.add_child(host)
		host.setup(pc_lib, SyncAdapterTrainLog.new(), SyncPairing.new(base.path_join("pc_user/p.json"), base.path_join("pc_user/d.json"), "PC"))
		host.start(0, "127.0.0.1")
		await start_app()
		await shot("shelf_unpaired")
		app.sync.pair_dialog()
		await create_timer(2.0).timeout
		await shot("pair_list")
		app.sync.code_dialog({"ip": "192.168.1.20", "port": 47811, "name": "PC"})
		await shot("code")
		(app.find_child("SyncCodeEdit", true, false) as LineEdit).text = "000000"
		(app.find_child("SyncCodeError", true, false) as Label).text = "That code isn't right. Check the code on the PC. 4 tries left."
		await shot("code_wrong")
		pair_file("host", "PC")
		app.sync.first_sync_dialog(SyncPlan.MODE_TAKE_REMOTE)
		await shot("first_sync")
		var parts := app.sync.progress_overlay()
		(parts[0] as Label).text = "Copying 4 of 12..."
		(parts[1] as ProgressBar).max_value = 12
		(parts[1] as ProgressBar).value = 3
		await shot("progress")
		app.close_overlay()
		await start_app()
		app.flash("SYNCED: 3 up, 5 down")
		await shot("shelf_synced")
		var changed: Array = []
		for b in app.store.books:
			for e in b.pages:
				if not LogStore.conflict_of(str(e.file)).is_empty():
					changed.append(str(b.folder).get_file() + "/" + str(e.file))
		app.sync.result_dialog({"ok": true, "message": "SYNCED: 3 up, 5 down", "notice": SyncAdapterTrainLog.new().conflict_notice(changed.size()), "changed": changed})
		await shot("result_conflicts")
		app.sync.result_dialog({"ok": false, "error": "unreachable", "message": app.sync.client.message_for("unreachable")})
		await shot("result_error")
		app.close_overlay()
		app.settings_dialog()
		await scroll_to("SyncSection")
		await shot("settings")
		app.close_overlay()
		var notes := app.store.find_book(LogStore.SCRAPS_ID)
		for e in notes.pages:
			if not LogStore.conflict_of(str(e.file)).is_empty():
				app.open_page(str(notes.id), str(e.id))
		await shot("conflict_page")
		var tr := app.store.book_of_kind("journal")
		app.journal_month = Time.get_date_string_from_system().left(7)
		app.open_book(str(tr.id))
		await shot("training_conflict")
		host.stop()
	if app.sync.host != null:
		app.sync.host.stop()
	quit()
