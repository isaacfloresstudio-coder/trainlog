extends SceneTree

## Sync over real sockets: SyncHost (the PC) and SyncClient (the phone) in one process on
## 127.0.0.1, two temp TrainLog libraries under %LOCALAPPDATA%\Temp, pair files in the temp dir.
## Covers discovery, pairing (wrong code, right code), the first sync (USE THE PC'S LIBRARY),
## edits both ways, delete propagation, the double-set day page merging line-wise, a conflict
## copy, an interrupted sync that resumes, bad auth / replay / clock / path rejections, and a
## byte-for-byte comparison of both libraries after every sync.

const TIME_LIMIT_S := 100.0

var failed := false
var checks := 0
var elapsed := 0.0
var tmp := ""
var pc_root := ""
var phone_root := ""
var host: SyncHost
var client: SyncClient
var pc_pairing: SyncPairing
var phone_pairing: SyncPairing
var ad := SyncAdapterTrainLog.new()
var synced_events: Array = []


func check(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed = true
		push_error("FAIL: " + what)
		print("FAIL: ", what)


func _initialize() -> void:
	tmp = OS.get_environment("LOCALAPPDATA").replace("\\", "/").path_join("Temp/trainlog-sync-tests/loop-%d" % Time.get_ticks_usec())
	pc_root = tmp.path_join("pc/Logbook")
	phone_root = tmp.path_join("phone/Logbook")
	DirAccess.make_dir_recursive_absolute(pc_root)
	DirAccess.make_dir_recursive_absolute(phone_root)
	_run()


func _process(delta: float) -> bool:
	elapsed += delta
	if elapsed > TIME_LIMIT_S:
		print("FAIL: loopback test timed out")
		quit(1)
	return false


func _finish() -> void:
	if host != null:
		host.stop()
	if not failed:
		_rm_rf(tmp)
	else:
		print("libraries kept for a look: ", tmp)
	print("sync loopback: %d checks, %s" % [checks, "FAILED" if failed else "all passed"])
	quit(1 if failed else 0)


func _store(root_dir: String) -> LogStore:
	var s := LogStore.new(root_dir)
	s.load_all()
	return s


func _run() -> void:
	await process_frame
	# ---- two libraries: the PC's with real workouts, the phone's brand new
	var pc := _store(pc_root)
	var tr := pc.book_of_kind("journal")
	var d18 := pc.open_journal_day(tr, "2026-12-18")
	d18.body = "[Pull]\nRing row  3x12\nRing pull-up  3x8\n\n[Legs]\nPistol squat  3x6/side\n"
	pc.save_page(tr, d18)
	var notes := pc.find_book(LogStore.SCRAPS_ID)
	var ideas := pc.create_page(notes, "Ideas")
	ideas.body = "Try rings turned out\n"
	pc.save_page(notes, ideas)
	var prog := pc.create_book("Upper Lower", "routines", 3, "a program")
	var up := pc.create_page(prog, "Upper")
	up.body = "[Push]\nRing dip  3x8\n"
	pc.save_page(prog, up)
	pc.state["settings"] = {"units": "lb", "ui_scale": 1.5}
	pc.save_state()
	var phone := _store(phone_root)
	phone.state["settings"] = {"ui_scale": 2.5}
	phone.save_state()

	pc_pairing = SyncPairing.new(tmp.path_join("pc_user/sync_pairs.json"), tmp.path_join("pc_user/sync_device.json"), "PC")
	phone_pairing = SyncPairing.new(tmp.path_join("phone_user/sync_pairs.json"), tmp.path_join("phone_user/sync_device.json"), "Phone")
	var disc_port := 48000 + randi() % 900
	host = SyncHost.new()
	host.discovery_port = disc_port
	root.add_child(host)
	host.setup(pc_root, ad, pc_pairing)
	check(host.start(0, "127.0.0.1") == OK and host.port > 0, "host listens on 127.0.0.1")
	host.synced.connect(func(peer, info): synced_events.append(info))
	client = SyncClient.new()
	client.discovery_port = disc_port
	client.timeout_ms = 5000
	root.add_child(client)
	client.setup(phone_root, ad, phone_pairing)

	# ---- discovery + pairing
	var hosts: Array = await client.discover(0.5, ["127.0.0.1"])
	check(hosts.size() == 1 and hosts[0].port == host.port and hosts[0].name == "PC" and hosts[0].library_id == pc_pairing.library_info(pc_root).library_id,
		"discovery finds the PC: %s" % [hosts])
	var closed: Dictionary = await client.pair("127.0.0.1", host.port, "123456")
	check(not closed.ok and closed.error == "pairing_closed", "no pairing unless the PC shows a code")
	var code := host.open_pairing()
	var wrong := "000000" if code != "000000" else "111111"
	var bad: Dictionary = await client.pair("127.0.0.1", host.port, wrong)
	check(not bad.ok and bad.error == "wrong_code" and bad.attempts_left == 4, "wrong code rejected (4 tries left): %s" % [bad])
	var paired: Dictionary = await client.pair("127.0.0.1", host.port, code)
	check(paired.ok and paired.peer_id == pc_pairing.device().device_id, "paired: %s" % [paired])
	var phone_id := str(phone_pairing.device().device_id)
	check(pc_pairing.get_pair(phone_id).secret == phone_pairing.get_pair(paired.peer_id).secret, "both sides hold the same pair secret")
	check(FileAccess.file_exists(tmp.path_join("pc_user/sync_pairs.json")) and FileAccess.file_exists(tmp.path_join("phone_user/sync_pairs.json")), "pair files at the injected paths")
	var peer: String = paired.peer_id

	# ---- first sync: the phone is new, so the default is the PC's library
	var r: Dictionary = await client.sync("127.0.0.1", host.port, peer)
	check(not r.ok and r.error == "first_sync" and r.default_mode == SyncPlan.MODE_TAKE_REMOTE, "first sync asks; default = USE THE PC'S LIBRARY: %s" % [r])
	r = await client.sync_paired("", SyncPlan.MODE_TAKE_REMOTE, ["127.0.0.1"])
	check(r.ok and r.down > 0 and r.message.begins_with("SYNCED:"), "first sync (take remote): %s" % [r])
	_same_libraries("after first sync")
	check(_has_dir_prefix(phone_root.path_join(".backups"), "before-first-sync"), "the phone's library was backed up before it was replaced")
	check(pc_pairing.library_info(pc_root).library_id == phone_pairing.library_info(phone_root).library_id, "both adopt one library_id")
	var ps = JSON.parse_string(LogStore.read_text(phone_root.path_join(".logbook/state.json")))
	check(ps.settings.units == "lb" and ps.settings.ui_scale == 2.5, "phone got the PC's settings but kept its own UI scale: %s" % [ps.settings])
	check(LogStore.read_text(pc_root.path_join(".sync/base-%s.json" % phone_id)) == LogStore.read_text(phone_root.path_join(".sync/base-%s.json" % peer)), "both sides wrote the same base")
	check(synced_events.size() == 1, "host reported the sync")
	phone = _store(phone_root)
	check(phone.load_page(phone.book_of_kind("journal"), str(d18.id)).body == d18.body, "the PC's workout opens on the phone")
	pc = _store(pc_root)
	r = await client.sync("127.0.0.1", host.port, peer)
	check(r.ok and r.up == 0 and r.down == 0 and r.deleted == 0, "reloading both apps changes nothing to sync: %s" % [r])

	# ---- edits both ways
	notes = pc.find_book(LogStore.SCRAPS_ID)
	ideas = pc.load_page(notes, str(ideas.id))
	ideas.body = "Try rings turned out\nAnd false grip\n"
	pc.save_page(notes, ideas)
	var pcp := pc.create_page(notes, "PC page")
	pcp.body = "from the PC\n"
	pc.save_page(notes, pcp)
	var ptr := phone.book_of_kind("journal")
	var d19 := phone.open_journal_day(ptr, "2026-12-19")
	d19.body = "[Pull]\nRing row  3x12\nRing pull-up  3x8\n\n[Legs]\nPistol squat  3x6/side\n"
	phone.save_page(ptr, d19)
	r = await client.sync("127.0.0.1", host.port, peer)
	check(r.ok and r.up >= 2 and r.down >= 3 and r.conflicts == 0, "edits both ways: %s" % [r])
	_same_libraries("after edits both ways")
	pc = _store(pc_root)
	phone = _store(phone_root)
	check(pc.load_page(pc.book_of_kind("journal"), str(d19.id)).body == d19.body, "the phone's day is on the PC")
	check(phone.load_page(phone.find_book(LogStore.SCRAPS_ID), str(pcp.id)).body == "from the PC\n", "the PC's page is on the phone")

	# ---- delete on the phone travels to the PC (into .backups/sync-deleted)
	check(phone.trash_page(phone.find_book(LogStore.SCRAPS_ID), str(pcp.id)), "phone trashes a page")
	r = await client.sync("127.0.0.1", host.port, peer)
	check(r.ok and r.deleted == 1, "delete sync: %s" % [r])
	check(not FileAccess.file_exists(pc_root.path_join("Notes/PC page.md"))
		and FileAccess.file_exists(pc_root.path_join(".backups/sync-deleted %s/Notes/PC page.md" % Time.get_date_string_from_system())), "deleted on the PC too, kept in .backups/sync-deleted")
	_same_libraries("after delete")
	pc = _store(pc_root)
	check(pc.page_entry(pc.find_book(LogStore.SCRAPS_ID), str(pcp.id)).is_empty(), "the PC's Notes no longer lists it")

	# ---- the double-set case: the same day edited on both, in different sections
	phone = _store(phone_root)
	ptr = phone.book_of_kind("journal")
	var pd := phone.load_page(ptr, str(d19.id))
	pd.body = str(pd.body).replace("Ring pull-up  3x8\n", "Ring pull-up  3x8\nFront lever adv tuck  5x10s\n")
	phone.save_page(ptr, pd)
	var ctr := pc.book_of_kind("journal")
	var cd := pc.load_page(ctr, str(d19.id))
	cd.body = str(cd.body).replace("Pistol squat  3x6/side\n", "Pistol squat  3x6/side\nNordic curl  3x5\n")
	pc.save_page(ctr, cd)
	r = await client.sync("127.0.0.1", host.port, peer)
	check(r.ok and r.merged >= 1 and r.conflicts == 0, "double-set day merges cleanly: %s" % [r])
	_same_libraries("after the double-set merge")
	pc = _store(pc_root)
	var merged := str(pc.load_page(pc.book_of_kind("journal"), str(d19.id)).body)
	check(merged.count("Ring row  3x12") == 1 and merged.count("Front lever adv tuck") == 1 and merged.count("Nordic curl") == 1
		and merged.count("Pistol squat") == 1 and not merged.contains("[From"), "merged day: every set exactly once: %s" % JSON.stringify(merged))

	# ---- a conflict copy: the same Notes page changed differently on both
	phone = _store(phone_root)
	var pn := phone.find_book(LogStore.SCRAPS_ID)
	var pi := phone.load_page(pn, str(ideas.id))
	pi.body = "Phone version\n"
	phone.save_page(pn, pi)
	notes = pc.find_book(LogStore.SCRAPS_ID)
	var ci := pc.load_page(notes, str(ideas.id))
	ci.body = "PC version\n"
	pc.save_page(notes, ci)
	r = await client.sync("127.0.0.1", host.port, peer)
	check(r.ok and r.conflicts == 1 and r.notice.begins_with("1 page changed on both"), "conflict reported: %s" % [r])
	var copy_rel := "Notes/Ideas (conflict PC %s).md" % Time.get_date_string_from_system()
	check(FileAccess.file_exists(phone_root.path_join(copy_rel)) and FileAccess.file_exists(pc_root.path_join(copy_rel)), "conflict copy on both sides")
	_same_libraries("after the conflict")
	for s in [_store(pc_root), _store(phone_root)]:
		var nb: Dictionary = s.find_book(LogStore.SCRAPS_ID)
		var bodies: Array = nb.pages.map(func(e): return str(s.load_page(nb, str(e.id)).body))
		check(bodies.has("Phone version\n") and bodies.has("PC version\n"), "both versions are pages of Notes: %s" % [bodies])
	check(str(_store(pc_root).load_page(_store(pc_root).find_book(LogStore.SCRAPS_ID), str(ideas.id)).body) == "Phone version\n", "the original keeps the phone's (local) text, the copy holds the PC's")

	# ---- an interrupted sync leaves the old base, the next one finishes it
	pc = _store(pc_root)
	notes = pc.find_book(LogStore.SCRAPS_ID)
	for i in 3:
		var np := pc.create_page(notes, "New %d" % i)
		np.body = "page %d\n" % i
		pc.save_page(notes, np)
	phone = _store(phone_root)
	var pt := phone.book_of_kind("journal")
	var d20 := phone.open_journal_day(pt, "2026-12-20")
	d20.body = "L-sit  3x15s\n"
	phone.save_page(pt, d20)
	var base_before := LogStore.read_text(phone_root.path_join(".sync/base-%s.json" % peer))
	var host_base_before := LogStore.read_text(pc_root.path_join(".sync/base-%s.json" % phone_id))
	client.abort_after = 2
	r = await client.sync("127.0.0.1", host.port, peer)
	client.abort_after = -1
	check(not r.ok and r.error == "interrupted" and r.message.contains("sync again"), "sync interrupted: %s" % [r])
	check(LogStore.read_text(phone_root.path_join(".sync/base-%s.json" % peer)) == base_before
		and LogStore.read_text(pc_root.path_join(".sync/base-%s.json" % phone_id)) == host_base_before, "an interrupted sync keeps the old base on both sides")
	check(_count_files(phone_root, ".sync-tmp") == 0 and _count_files(pc_root, ".sync-tmp") == 0, "no .sync-tmp files left behind")
	r = await client.sync("127.0.0.1", host.port, peer)
	check(r.ok and r.conflicts == 0, "the next sync resumes: %s" % [r])
	_same_libraries("after the resumed sync")

	# ---- a file the phone wrote but then can't see (Android scoped storage): stop, never delete it on the PC
	pc = _store(pc_root)
	notes = pc.find_book(LogStore.SCRAPS_ID)
	var lost := pc.create_page(notes, "Lost write")
	lost.body = "keep me\n"
	pc.save_page(notes, lost)
	var lost_base := LogStore.read_text(phone_root.path_join(".sync/base-%s.json" % peer))
	client.after_download_for_test = func(path: String): DirAccess.remove_absolute(path)
	r = await client.sync("127.0.0.1", host.port, peer)
	client.after_download_for_test = Callable()
	check(not r.ok and r.error == "local_write_lost" and r.message.contains("Nothing was deleted"), "a lost local write stops the sync: %s" % [r])
	check(_count_files(pc_root, "Lost write") > 0, "a lost local write keeps the PC file")
	check(LogStore.read_text(phone_root.path_join(".sync/base-%s.json" % peer)) == lost_base, "a lost local write commits nothing")
	r = await client.sync("127.0.0.1", host.port, peer)
	check(r.ok, "the next sync recovers: %s" % [r])
	_same_libraries("after the lost-write recovery")

	# ---- bad auth
	var forged := SyncPairing.new(tmp.path_join("forged/sync_pairs.json"), tmp.path_join("phone_user/sync_device.json"), "Phone")
	var fp := phone_pairing.get_pair(peer).duplicate()
	fp.secret = SyncPairing.random_hex(32)
	forged.save_pair(peer, fp)
	var bad_client := SyncClient.new()
	root.add_child(bad_client)
	bad_client.setup(phone_root, ad, forged)
	bad_client.timeout_ms = 5000
	r = await bad_client.sync("127.0.0.1", host.port, peer)
	check(not r.ok and r.error == "auth", "a wrong pair secret is rejected: %s" % [r])
	var stranger := SyncPairing.new(tmp.path_join("stranger/sync_pairs.json"), tmp.path_join("stranger/sync_device.json"), "Other")
	stranger.save_pair(peer, fp)
	bad_client.setup(phone_root, ad, stranger)
	r = await bad_client.sync("127.0.0.1", host.port, peer)
	check(not r.ok and r.error == "auth", "an unpaired device is rejected: %s" % [r])
	var secret := str(phone_pairing.get_pair(peer).secret)
	var no_auth: Dictionary = await _raw("GET", "/manifest", {})
	check(no_auth.status == 401, "no auth headers -> 401")
	var ts := str(int(Time.get_unix_time_from_system()))
	var good_h := {"X-Sync-Device": phone_id, "X-Sync-Ts": ts, "X-Sync-Auth": SyncPairing.request_auth(secret, "GET", "/manifest", "".sha256_text(), ts)}
	var once: Dictionary = await _raw("GET", "/manifest", good_h)
	var twice: Dictionary = await _raw("GET", "/manifest", good_h)
	check(once.status == 200 and twice.status == 401, "a replayed request is rejected (%d, %d)" % [once.status, twice.status])
	var old_ts := str(int(Time.get_unix_time_from_system()) - 600)
	var stale: Dictionary = await _raw("GET", "/manifest", {"X-Sync-Device": phone_id, "X-Sync-Ts": old_ts,
		"X-Sync-Auth": SyncPairing.request_auth(secret, "GET", "/manifest", "".sha256_text(), old_ts)})
	check(stale.status == 401 and stale.body.contains("clock"), "a timestamp 10 min off is rejected")
	var tampered_ts := str(int(Time.get_unix_time_from_system()))
	var tampered: Dictionary = await _raw("GET", "/manifest", {"X-Sync-Device": phone_id, "X-Sync-Ts": tampered_ts,
		"X-Sync-Auth": SyncPairing.request_auth(secret, "GET", "/hello", "".sha256_text(), tampered_ts)})
	check(tampered.status == 401, "a signature for another path is rejected")
	for evil in ["../outside.md", ".sync/base-x.json", "Notes/../../x.md"]:
		var t: String = "/file?p=" + str(evil).uri_encode()
		var ets := str(int(Time.get_unix_time_from_system()))
		var e: Dictionary = await _raw("GET", t, {"X-Sync-Device": phone_id, "X-Sync-Ts": ets, "X-Sync-Auth": SyncPairing.request_auth(secret, "GET", t, "".sha256_text(), ets)})
		check(e.status == 400, "unsafe path %s refused (%d)" % [evil, e.status])
	var body := "evil".to_utf8_buffer()
	var pt_target := "/file?p=" + "Notes/x.md".uri_encode()
	var pts := str(int(Time.get_unix_time_from_system()))
	var put_bad: Dictionary = await _raw("PUT", pt_target, {"X-Sync-Device": phone_id, "X-Sync-Ts": pts, "X-Sha256": SyncManifest.sha256_hex(body),
		"X-Sync-Auth": SyncPairing.request_auth(secret, "PUT", pt_target, "0".repeat(64), pts)}, body)
	check(put_bad.status == 401 and not FileAccess.file_exists(pc_root.path_join("Notes/x.md")) and not FileAccess.file_exists(pc_root.path_join("Notes/x.md.sync-tmp")),
		"a PUT whose signature doesn't match its body writes nothing")

	# ---- final: one more sync is a no-op and the libraries match byte for byte
	r = await client.sync("127.0.0.1", host.port, peer)
	check(r.ok and r.up == 0 and r.down == 0 and r.deleted == 0, "final sync has nothing to do: %s" % [r])
	_same_libraries("final")
	await _first_sync_modes(peer, phone_id)
	host.stop()
	r = await client.sync("127.0.0.1", host.port, peer)
	check(not r.ok and r.error == "unreachable" and r.message == "Can't find your PC. Is TrainLog open on it and on the same Wi-Fi?", "PC gone -> plain words: %s" % [r.message])
	_finish()


## COMBINE BOTH and USE THIS PHONE'S LIBRARY ON THE PC on fresh library pairs (same devices).
func _first_sync_modes(peer: String, phone_id: String) -> void:
	var old_phone := phone_root
	# a PC library that isn't the one the phone synced with -> refused
	pc_root = tmp.path_join("pc2/Logbook")
	var pc := _store(pc_root)
	host.setup(pc_root, ad, pc_pairing)
	var r: Dictionary = await client.sync("127.0.0.1", host.port, peer)
	check(not r.ok and r.error == "different_library", "the PC opened another library -> refused: %s" % [r])
	# COMBINE BOTH: both have workouts; the phone renamed its Training book
	var tr := pc.book_of_kind("journal")
	for day in ["2026-12-01", "2026-12-18"]:
		var p := pc.open_journal_day(tr, day)
		p.body = "PC %s\nRing row  3x12\n" % day
		pc.save_page(tr, p)
	phone_root = tmp.path_join("phone2/Logbook")
	var phone := _store(phone_root)
	var ptr := phone.book_of_kind("journal")
	phone.update_book(ptr, "Workouts", "journal", 7, "")
	for day in ["2026-12-10", "2026-12-18"]:
		var p := phone.open_journal_day(ptr, day)
		p.body = "Phone %s\nPistol squat  3x6/side\n" % day
		phone.save_page(ptr, p)
	client.setup(phone_root, ad, phone_pairing)
	r = await client.sync("127.0.0.1", host.port, peer)
	check(r.error == "first_sync" and r.default_mode == SyncPlan.MODE_COMBINE, "a phone with workouts defaults to COMBINE BOTH: %s" % [r])
	r = await client.sync("127.0.0.1", host.port, peer, SyncPlan.MODE_COMBINE)
	check(r.ok and r.conflicts == 1 and r.conflict_paths == ["Training/2026-12-18.md"], "combine: only the day on both sides conflicts: %s" % [r])
	_same_libraries("after combine")
	check(_has_dir_prefix(phone_root.path_join(".backups"), "before-first-sync") and _has_dir_prefix(pc_root.path_join(".backups"), "before-first-sync"), "combine backs up both libraries")
	for s in [_store(pc_root), _store(phone_root)]:
		var journals: Array = s.books.filter(func(b): return str(b.kind) == "journal")
		var t: Dictionary = journals[0] if journals.size() == 1 else {}
		check(journals.size() == 1 and str(t.folder).get_file() == "Training" and str(t.id) == str(tr.id), "one Training book (the PC's id), matched by kind")
		var days: Dictionary = s.journal_days(t)
		check(days.has("2026-12-01") and days.has("2026-12-10") and days.has("2026-12-18"), "every day from both libraries: %s" % [days.keys()])
		var bodies: Array = t.pages.map(func(e): return str(s.load_page(t, str(e.id)).body))
		check(bodies.has("Phone 2026-12-18\nPistol squat  3x6/side\n") and bodies.has("PC 2026-12-18\nRing row  3x12\n"), "both versions of the shared day are pages")
		check(s.find_book(LogStore.SCRAPS_ID).pages.size() == 1, "the two empty Scratch pages became one")
	r = await client.sync("127.0.0.1", host.port, peer)
	check(r.ok and r.up == 0 and r.down == 0, "after combine nothing left to sync: %s" % [r])
	# USE THIS PHONE'S LIBRARY ON THE PC
	pc_root = tmp.path_join("pc3/Logbook")
	pc = _store(pc_root)
	var pn := pc.find_book(LogStore.SCRAPS_ID)
	var only_pc := pc.create_page(pn, "Only on the PC")
	only_pc.body = "x\n"
	pc.save_page(pn, only_pc)
	host.setup(pc_root, ad, pc_pairing)
	phone_root = old_phone
	client.setup(phone_root, ad, phone_pairing)
	DirAccess.remove_absolute(phone_root.path_join(".sync/base-%s.json" % peer))   # as if never synced
	r = await client.sync("127.0.0.1", host.port, peer, SyncPlan.MODE_GIVE_LOCAL)
	check(r.ok and r.deleted >= 1 and r.down == 0, "give local: %s" % [r])
	_same_libraries("after give local")
	check(not FileAccess.file_exists(pc_root.path_join("Notes/Only on the PC.md")) and _has_dir_prefix(pc_root.path_join(".backups"), "before-first-sync"),
		"the PC's own page went (backed up first)")


## Every synced file is the same on both sides (state.json: the same apart from device keys).
func _same_libraries(when: String) -> void:
	var a := SyncManifest.build(pc_root, ad.excludes(), null, false)
	var b := SyncManifest.build(phone_root, ad.excludes(), null, false)
	var diffs: Array = []
	var keys: Array = a.keys()
	for k in b:
		if not keys.has(k):
			keys.append(k)
	for k in keys:
		if not a.has(k) or not b.has(k):
			diffs.append(k + (" (PC only)" if a.has(k) else " (phone only)"))
		elif k == SyncAdapterTrainLog.STATE_PATH:
			if ad.view(k, FileAccess.get_file_as_bytes(pc_root.path_join(k))) != ad.view(k, FileAccess.get_file_as_bytes(phone_root.path_join(k))):
				diffs.append(k + " (shared keys differ)")
		elif FileAccess.get_file_as_bytes(pc_root.path_join(k)) != FileAccess.get_file_as_bytes(phone_root.path_join(k)):
			diffs.append(k)
	check(diffs.is_empty() and keys.size() > 5, "%s: libraries identical byte for byte (%d files) %s" % [when, keys.size(), diffs])


func _raw(method: String, target: String, headers: Dictionary, body: PackedByteArray = PackedByteArray()) -> Dictionary:
	var http := HTTPClient.new()
	http.connect_to_host("127.0.0.1", host.port)
	while http.get_status() in [HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING]:
		http.poll()
		await process_frame
	var h := PackedStringArray()
	for k in headers:
		h.append("%s: %s" % [k, headers[k]])
	http.request_raw(SyncClient.METHODS[method], target, h, body)
	while http.get_status() == HTTPClient.STATUS_REQUESTING:
		http.poll()
		await process_frame
	var status := http.get_response_code()
	var out := PackedByteArray()
	while http.get_status() == HTTPClient.STATUS_BODY:
		http.poll()
		var c := http.read_response_body_chunk()
		if c.is_empty():
			await process_frame
		out.append_array(c)
	http.close()
	return {"status": status, "body": out.get_string_from_utf8()}


func _has_dir_prefix(dir: String, prefix: String) -> bool:
	for d in DirAccess.get_directories_at(dir):
		if d.begins_with(prefix):
			return true
	return false


func _count_files(dir: String, suffix: String) -> int:
	var n := 0
	var d := DirAccess.open(dir)
	if d == null:
		return 0
	d.include_hidden = true
	for f in d.get_files():
		if f.contains(suffix):   # old "a.md.sync-tmp" and new "a.sync-tmp.md"
			n += 1
	for sub in d.get_directories():
		n += _count_files(dir.path_join(sub), suffix)
	return n


func _rm_rf(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	d.include_hidden = true
	for f in d.get_files():
		DirAccess.remove_absolute(path.path_join(f))
	for sub in d.get_directories():
		_rm_rf(path.path_join(sub))
	DirAccess.remove_absolute(path)
