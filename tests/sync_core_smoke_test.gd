extends SceneTree

## Sync core (no network): every row of the three-way table and the first-sync modes from the
## shared vectors (tests/sync/vectors.json), diff3 and JSON merge vectors, the manifest (excludes,
## hash cache), and TrainLog's adapter: state.json device-only keys, book.json merge, page merge
## (the double-set case: one day page edited on both sides merges line-wise, no duplicates),
## conflict copies registered as pages, starter-library detection, COMBINE BOTH kind matching.

var failed := false
var checks := 0


func check(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed = true
		push_error("FAIL: " + what)
		print("FAIL: ", what)


func _initialize() -> void:
	var tmp := OS.get_environment("LOCALAPPDATA").replace("\\", "/").path_join("Temp/trainlog-sync-tests/core-%d" % Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(tmp)
	var vectors = JSON.parse_string(FileAccess.get_file_as_string("res://tests/sync/vectors.json"))
	check(vectors is Dictionary, "vectors.json parses")
	_plan_vectors(vectors.plan)
	_diff3_vectors(vectors.diff3)
	_json_vectors(vectors.json_merge)
	_manifest(tmp.path_join("manifest"))
	_adapter_state()
	_adapter_book()
	_adapter_pages(tmp.path_join("pages"))
	_adapter_conflict_copy(tmp.path_join("copy"))
	_adapter_first_sync(tmp.path_join("first"))
	_pairing_crypto(tmp.path_join("pairing"))
	_rm_rf(tmp)
	print("sync core: %d checks, %s" % [checks, "FAILED" if failed else "all passed"])
	quit(1 if failed else 0)


func _plan_vectors(cases: Array) -> void:
	for c in cases:
		var r := SyncPlan.plan(c.base, c.local, c.remote, str(c.mode))
		var got: Array = r.actions.map(func(a): return [a.op, a.path])
		check(SyncMerge.same(got, c.actions), "plan %s: %s" % [c.name, got])
		check(SyncMerge.same(r.base, c.base_after), "plan %s: base after %s" % [c.name, r.base])
	check(cases.size() >= 20, "all plan vectors ran (%d)" % cases.size())
	# manifests with {sha256, size, mtime} values work the same
	var r2 := SyncPlan.plan({"a": "1"}, {"a": {"sha256": "2", "size": 1, "mtime": 0}}, {"a": {"sha256": "1", "size": 1, "mtime": 0}})
	check(r2.actions.size() == 1 and r2.actions[0].op == "upload", "manifest-shaped inputs")


func _diff3_vectors(cases: Array) -> void:
	for c in cases:
		var m := SyncMerge.diff3(c.base, c.local, c.remote)
		check(m.clean == c.clean, "diff3 %s: clean=%s" % [c.name, m.clean])
		if c.clean and m.clean:
			check(m.text == c.result, "diff3 %s: text %s" % [c.name, JSON.stringify(m.text)])
	# the merged double-set page: every set exactly once
	var ds: Dictionary = cases.filter(func(c): return str(c.name).begins_with("TrainLog double-set"))[0]
	var merged: String = SyncMerge.diff3(ds.base, ds.local, ds.remote).text
	check(merged.count("Ring row  3x12") == 1 and merged.count("Pistol squat") == 1 and merged.count("Front lever") == 1
		and merged.count("Nordic curl") == 1, "double-set: no line is duplicated")


func _json_vectors(cases: Array) -> void:
	for c in cases:
		var got
		if c.fn == "merge_keys":
			got = SyncMerge.merge_keys(c.base, c.local, c.remote)
		else:
			got = SyncMerge.merge_id_list(c.base, c.local, c.remote, "id", str(c.get("order_from", "local")), "local", str(c.get("dedupe_key", "")))
		check(SyncMerge.same(got, c.result), "json %s: %s" % [c.name, JSON.stringify(got)])


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _manifest(root: String) -> void:
	var ad := SyncAdapterTrainLog.new()
	_write(root.path_join("Training/book.json"), "{}")
	_write(root.path_join("Training/2026-12-20.md"), "day")
	_write(root.path_join("Training/.history/abc/2026-12-20 101010-000.md"), "old")
	_write(root.path_join(".backups/x/book.json"), "{}")
	_write(root.path_join(".trash/Notes/a.md"), "gone")
	_write(root.path_join(".logbook/state.json"), JSON.stringify({"last_page": "p1", "shelf_order": ["a"]}))
	_write(root.path_join("Notes/a.md.tmp"), "x")
	_write(root.path_join("Notes/a.md.bak"), "x")
	_write(root.path_join("Notes/a.md.sync-tmp"), "x")
	_write(root.path_join("Notes/a.sync-tmp.md"), "x")
	_write(root.path_join("Notes/desktop.ini"), "x")
	_write(root.path_join("Notes/Thumbs.db"), "x")
	_write(root.path_join("Notes/b c.md"), "keep")
	var m := SyncManifest.build(root, ad.excludes(), ad)
	var keys: Array = m.keys()
	keys.sort()
	check(SyncMerge.same(keys, [".logbook/state.json", "Notes/b c.md", "Training/2026-12-20.md", "Training/book.json"]), "manifest excludes: %s" % [keys])
	check(str(m["Notes/b c.md"].sha256) == "keep".sha256_text() and int(m["Notes/b c.md"].size) == 4, "sha256 + size of a file")
	check(FileAccess.file_exists(root.path_join(".sync/hashcache.json")), "hash cache written in .sync/")
	check(SyncManifest.is_excluded("Book/.history/x/y.md") and SyncManifest.is_excluded(".sync/base-x.json") and not SyncManifest.is_excluded("Book/a.md"), "is_excluded")
	check(not SyncManifest.is_safe_rel("../x.md") and not SyncManifest.is_safe_rel("/x.md") and not SyncManifest.is_safe_rel("a\\b.md")
		and not SyncManifest.is_safe_rel("C:/x.md") and not SyncManifest.is_safe_rel(".backups/a.md") and SyncManifest.is_safe_rel("Notes/b c.md"), "is_safe_rel")
	# state.json is hashed without its device-only keys
	var other := root.path_join("other")
	_write(other.path_join(".logbook/state.json"), JSON.stringify({"shelf_order": ["a"], "last_page": "p9", "window": {"w": 1}}, "\t"))
	var m2 := SyncManifest.build(other, ad.excludes(), ad)
	check(str(m2[".logbook/state.json"].sha256) == str(m[".logbook/state.json"].sha256), "state.json: device-only keys don't change its sync hash")
	# the cache: an unchanged older file is not re-hashed (proved by a planted hash)...
	OS.delay_msec((SyncManifest.RACY_SECONDS + 1) * 1000 + 100)
	SyncManifest.build(root, ad.excludes(), ad)
	var cache = JSON.parse_string(FileAccess.get_file_as_string(root.path_join(".sync/hashcache.json")))
	cache["Notes/b c.md"]["sha256"] = "planted"
	_write(root.path_join(".sync/hashcache.json"), JSON.stringify(cache))
	var m3 := SyncManifest.build(root, ad.excludes(), ad)
	check(str(m3["Notes/b c.md"].sha256) == "planted", "hash cache hit by size+mtime")
	# ... and a changed file is
	_write(root.path_join("Notes/b c.md"), "changed!")
	var m4 := SyncManifest.build(root, ad.excludes(), ad)
	check(str(m4["Notes/b c.md"].sha256) == "changed!".sha256_text(), "changed file re-hashed")
	# atomic write + delete to .backups/sync-deleted
	check(SyncManifest.write_bytes_atomic(root.path_join("Notes/b c.md"), "v2".to_utf8_buffer()) and FileAccess.get_file_as_string(root.path_join("Notes/b c.md")) == "v2"
		and not FileAccess.file_exists(root.path_join("Notes/b c.sync-tmp.md")), "atomic replace")
	check(SyncManifest.scratch_for("x/Notes/a.md") == "x/Notes/a.sync-tmp.md" and SyncManifest.scratch_for("x/v1.2/take.wav", "sync-bak") == "x/v1.2/take.sync-bak.wav"
		and SyncManifest.scratch_for("x/v1.2/README") == "x/v1.2/README.sync-tmp", "scratch names keep the extension")
	check(SyncManifest.is_scratch_name("a.md.sync-tmp") and SyncManifest.is_scratch_name("a.sync-tmp.md") and not SyncManifest.is_scratch_name("a.md"), "scratch names recognised")
	check(SyncManifest.move_to_deleted(root, "Notes/b c.md"), "move_to_deleted")
	var dest := root.path_join(".backups/sync-deleted %s/Notes/b c.md" % Time.get_date_string_from_system())
	check(FileAccess.file_exists(dest) and not FileAccess.file_exists(root.path_join("Notes/b c.md")), "deleted file kept in .backups/sync-deleted")
	_write(root.path_join("Gone/only.md"), "x")
	SyncManifest.move_to_deleted(root, "Gone/only.md")
	check(not DirAccess.dir_exists_absolute(root.path_join("Gone")), "a folder emptied by a delete is removed")


func _state(d: Dictionary) -> PackedByteArray:
	return JSON.stringify(d, "\t").to_utf8_buffer()


func _adapter_state() -> void:
	var ad := SyncAdapterTrainLog.new()
	var phone := {"last_page": "p1", "recent": [1], "window": {"w": 2}, "shelf_order": ["a", "b"], "profiles": {"x": "rings"},
		"settings": {"units": "kg", "ui_scale": 2.0, "bw_kg": 80}}
	var pc := {"last_page": "p7", "recent": [7], "shelf_order": ["a", "b"], "profiles": {"x": "rings"},
		"settings": {"units": "kg", "ui_scale": 1.0, "bw_kg": 80}}
	check(ad.view(".logbook/state.json", _state(phone)) == ad.view(".logbook/state.json", _state(pc)), "state view ignores device keys (incl. settings.ui_scale)")
	var incoming := phone.duplicate(true)
	incoming.settings.bw_kg = 82
	var written = JSON.parse_string(ad.apply_incoming(".logbook/state.json", _state(incoming), _state(pc)).get_string_from_utf8())
	check(written.last_page == "p7" and written.settings.ui_scale == 1.0 and written.settings.bw_kg == 82 and not written.has("window"),
		"incoming state.json keeps this device's own keys: %s" % [written])
	# three-way per key
	var base := ad.view(".logbook/state.json", _state(pc))
	var l := phone.duplicate(true)
	l.profiles = {"x": "rings", "y": "barbell"}
	var r := pc.duplicate(true)
	r.settings.units = "lb"
	r.examples_added = ["gym"]
	var m := ad.merge(".logbook/state.json", base, _state(l), _state(r))
	var md = JSON.parse_string(m.bytes.get_string_from_utf8())
	check(m.ok and md.profiles.has("y") and md.settings.units == "lb" and md.examples_added == ["gym"] and md.last_page == "p1"
		and md.settings.ui_scale == 2.0, "state.json merged per key, device keys stay local: %s" % [md])


func _book(pages: Array, extra: Dictionary = {}) -> PackedByteArray:
	var d := {"id": "book1", "title": "Training", "kind": "journal", "colour": 7, "note": "", "pages": pages, "created": "2026-01-01T00:00:00", "modified": "2026-12-01T00:00:00"}
	d.merge(extra, true)
	return JSON.stringify(d, "\t").to_utf8_buffer()


func _adapter_book() -> void:
	var ad := SyncAdapterTrainLog.new()
	var p1 := {"id": "1", "file": "2026-12-19.md"}
	var p2 := {"id": "2", "file": "2026-12-20.md"}
	var p3 := {"id": "3", "file": "2026-12-21.md"}
	var p4 := {"id": "4", "file": "2026-12-22.md"}
	var base := _book([p1, p2])
	var local := _book([p1, p2, p3], {"modified": "2026-12-21T10:00:00", "note": "phone note"})
	var remote := _book([p2, p4], {"modified": "2026-12-22T10:00:00", "colour": 3})
	var m := ad.merge("Training/book.json", base, local, remote)
	var d = JSON.parse_string(m.bytes.get_string_from_utf8())
	var ids: Array = d.pages.map(func(p): return p.id)
	check(m.ok and SyncMerge.same(ids, ["2", "4", "3"]), "book.json pages: union by id, page 1 deleted on the PC stays deleted: %s" % [ids])
	check(d.note == "phone note" and int(d.colour) == 3 and d.modified == "2026-12-22T10:00:00", "book.json fields: each side's own change kept")
	var both := ad.merge("Training/book.json", base, _book([p1, p2], {"title": "Phone", "modified": "2026-12-21T00:00:00"}),
		_book([p1, p2], {"title": "PC", "modified": "2026-12-22T00:00:00"}))
	check(JSON.parse_string(both.bytes.get_string_from_utf8()).title == "PC", "book.json: both renamed -> the later change wins")
	var ids_differ := ad.merge("Training/book.json", PackedByteArray(), _book([p1], {"id": "phone-id"}), _book([p1], {"id": "pc-id"}))
	check(JSON.parse_string(ids_differ.bytes.get_string_from_utf8()).id == "pc-id", "book.json: differing ids -> the PC's")


func _page(id: String, updated: String, body: String) -> String:
	return "---\nid: %s\nstatus: draft\ncreated: 2026-12-20T07:00:00\nupdated: %s\ndate: 2026-12-20\n---\n%s" % [id, updated, body]


func _adapter_pages(root: String) -> void:
	var ad := SyncAdapterTrainLog.new()
	_write(root.path_join("Training/book.json"), _book([]).get_string_from_utf8())
	_write(root.path_join("Notes/book.json"), _book([], {"id": "scraps", "kind": "notes"}).get_string_from_utf8())
	var v = JSON.parse_string(FileAccess.get_file_as_string("res://tests/sync/vectors.json"))
	var ds: Dictionary = v.diff3.filter(func(c): return str(c.name).begins_with("TrainLog double-set"))[0]
	# THE DOUBLE-SET CASE: the same day page (same path, one Training book after the first sync)
	# gets a set on the phone and another on the PC. It merges line by line, every set once.
	var base := _page("P1", "2026-12-20T07:30:00", ds.base)
	var phone := _page("P1", "2026-12-20T18:00:00", ds.local)
	var pc := _page("P1", "2026-12-20T19:00:00", ds.remote)
	var m := ad.merge("Training/2026-12-20.md", base.to_utf8_buffer(), phone.to_utf8_buffer(), pc.to_utf8_buffer(), {"root": root})
	check(m.ok and m.how == "diff3", "double-set: day page edited on both sides merges cleanly")
	var text: String = m.bytes.get_string_from_utf8() if m.ok else ""
	check(text == _page("P1", "2026-12-20T19:00:00", ds.result), "double-set: merged page = both sets once, later 'updated': %s" % JSON.stringify(text))
	var parsed := LogStore._parse_page(text)
	check(parsed.id == "P1" and parsed.title == "2026-12-20" and str(parsed.body).count("Ring row") == 1, "merged page still parses as a TrainLog page")
	# overlapping edits on a day page -> no clean merge (conflict copy)
	var clash := ad.merge("Training/2026-12-20.md", base.to_utf8_buffer(), _page("P1", "x", ds.base.replace("3x12", "3x10")).to_utf8_buffer(),
		_page("P1", "y", ds.base.replace("3x12", "4x12")).to_utf8_buffer(), {"root": root})
	check(not clash.ok, "overlapping day-page edits -> conflict copy")
	# a Notes page changed on both -> conflict copy (only day pages are line-merged)...
	var nb := _page("N1", "a", "# Ideas\nline\n")
	var nm := ad.merge("Notes/Ideas.md", nb.to_utf8_buffer(), _page("N1", "b", "# Ideas\nline\nphone\n").to_utf8_buffer(),
		_page("N1", "c", "# Ideas\npc\nline\n").to_utf8_buffer(), {"root": root})
	check(not nm.ok, "notes page changed on both -> conflict copy")
	# ... but when only the front matter differs it merges
	var fm := ad.merge("Notes/Ideas.md", nb.to_utf8_buffer(), _page("N1", "b", "# Ideas\nline\n").to_utf8_buffer(),
		_page("N1", "c", "# Ideas\nline\nmore\n").to_utf8_buffer(), {"root": root})
	check(fm.ok and fm.bytes.get_string_from_utf8() == _page("N1", "c", "# Ideas\nline\nmore\n"), "page with one-sided text change merges")
	check(SyncAdapterTrainLog.is_day_page("Training/2026-12-20.md", root) and not SyncAdapterTrainLog.is_day_page("Notes/2026-12-20.md", root)
		and not SyncAdapterTrainLog.is_day_page("Training/2026-12-20 (conflict PC 2026-12-22).md", root), "day pages = Training book, yyyy-mm-dd.md")


func _adapter_conflict_copy(root: String) -> void:
	var s := LogStore.new(root)
	s.load_all()
	var notes := s.find_book(LogStore.SCRAPS_ID)
	var page := s.create_page(notes, "Ideas")
	page.body = "mine"
	s.save_page(notes, page)
	var ad := SyncAdapterTrainLog.new()
	var orig_rel := "Notes/Ideas.md"
	var theirs := _page(str(page.id), "z", "# Ideas\ntheirs")
	var copy_rel := "Notes/Ideas (conflict PC 2026-12-22).md"
	var copy_bytes := ad.conflict_copy_bytes(orig_rel, theirs.to_utf8_buffer())
	SyncManifest.write_bytes_atomic(root.path_join(copy_rel), copy_bytes)
	var changed := ad.register_conflict_copy(root, copy_rel, orig_rel)
	check(changed == ["Notes/book.json"], "registering a conflict copy changes its book.json")
	var copy_id := str(LogStore._parse_page(copy_bytes.get_string_from_utf8()).id)
	check(copy_id != str(page.id) and not copy_id.is_empty(), "the conflict copy gets its own page id")
	var s2 := LogStore.new(root)
	s2.load_all()
	var nb := s2.find_book(LogStore.SCRAPS_ID)
	var ids: Array = nb.pages.map(func(e): return str(e.id))
	var files: Array = nb.pages.map(func(e): return str(e.file))
	check(files.find("Ideas (conflict PC 2026-12-22).md") == files.find("Ideas.md") + 1 and ids.has(copy_id), "copy listed right after the page: %s" % [files])
	check(s2.load_page(nb, copy_id).body == "theirs" and s2.load_page(nb, str(page.id)).body == "mine", "both versions open as pages")
	check(ad.conflict_notice(2) == "2 pages changed on both. Both versions are kept: compare and delete the one you don't want.", "notice text")


func _adapter_first_sync(root: String) -> void:
	var ad := SyncAdapterTrainLog.new()
	var fresh := root.path_join("fresh")
	LogStore.new(fresh).load_all()
	check(ad.is_starter_library(fresh), "a new library counts as starter books only")
	check(ad.is_starter_library(root.path_join("nothing")), "an empty folder counts as empty")
	var used := root.path_join("used")
	var s := LogStore.new(used)
	s.load_all()
	var day := s.open_journal_day(s.book_of_kind("journal"), "2026-12-20")
	day.body = "Ring row  3x12"
	s.save_page(s.book_of_kind("journal"), day)
	check(not ad.is_starter_library(used), "a library with a workout isn't a starter library")
	# COMBINE BOTH: the phone's Training (renamed "Workouts", own id) meets the PC's by kind
	var pc := root.path_join("pc")
	var ps := LogStore.new(pc)
	ps.load_all()
	var pc_training := ps.book_of_kind("journal")
	var t := s.book_of_kind("journal")
	s.update_book(t, "Workouts", "journal", 7, "")
	var old_id := str(t.id)
	var books := {}
	for b in ps.books:
		books[str(b.folder).get_file() + "/book.json"] = JSON.parse_string(LogStore.read_text(str(b.folder).path_join("book.json")))
	check(ad.combine_probe_paths(SyncManifest.build(pc, ad.excludes(), ad)).size() == ps.books.size(), "combine probes every book.json")
	var notes := ad.prepare_combine(used, books)
	check(DirAccess.dir_exists_absolute(used.path_join("Training")) and not DirAccess.dir_exists_absolute(used.path_join("Workouts")), "phone's Training folder takes the PC's name: %s" % [notes])
	var nb = JSON.parse_string(LogStore.read_text(used.path_join("Training/book.json")))
	check(str(nb.id) == str(pc_training.id) and str(nb.id) != old_id, "phone's Training takes the PC's id")
	check(not LogStore.read_text(used.path_join(".logbook/state.json")).contains(old_id), "state.json follows the new id")
	var s3 := LogStore.new(used)
	s3.load_all()
	check(s3.books.filter(func(b): return str(b.kind) == "journal").size() == 1 and s3.load_page(s3.book_of_kind("journal"), str(day.id)).body == "Ring row  3x12",
		"still one Training book with the workout after the match")


func _pairing_crypto(root: String) -> void:
	var host := SyncPairing.new(root.path_join("pc_pairs.json"), root.path_join("pc_device.json"), "PC")
	var phone := SyncPairing.new(root.path_join("phone_pairs.json"), root.path_join("phone_device.json"), "Phone")
	check(host.device().device_id != phone.device().device_id and host.device().device_id == host.device().device_id, "device ids per install, stable")
	check(FileAccess.file_exists(root.path_join("pc_device.json")), "device file at the injected path")
	var code := host.open_pairing()
	check(code.length() == 6 and code.is_valid_int(), "6-digit code")
	var begin := SyncPairing.client_begin()
	var me := phone.device()
	var start: Array = host.host_pair_start({"app": "trainlog", "device_id": me.device_id, "device_name": "Phone", "phone_nonce": begin.phone_nonce, "public_key": begin.public_key}, "trainlog", "lib")
	check(start[0] == 200, "pair start")
	check(host.host_pair_start({"app": "inkwell", "device_id": me.device_id, "phone_nonce": begin.phone_nonce, "public_key": begin.public_key}, "trainlog", "lib")[0] == 409, "only the same app pairs")
	var fin: Array = host.host_pair_finish({"device_id": me.device_id, "proof": SyncPairing.client_proof(code, begin, start[1].pc_nonce)}, "trainlog", "lib")
	check(fin[0] == 200 and SyncPairing.client_check_reply(code, begin, start[1].pc_nonce, fin[1].proof), "pair finish + PC proves the code")
	var secret := SyncPairing.client_secret(begin, fin[1].secret_enc)
	check(secret.length() == 64 and secret == str(host.get_pair(me.device_id).secret), "pair secret (32 bytes) reaches the phone encrypted")
	check(not host.is_pairing_open(), "pairing closes after success")
	# wrong codes: 5 then a new code
	var c1 := host.open_pairing()
	var new_codes := []
	host.code_changed.connect(func(c): new_codes.append(c))
	for i in 5:
		var st: Array = host.host_pair_start({"app": "trainlog", "device_id": me.device_id, "phone_nonce": begin.phone_nonce, "public_key": begin.public_key}, "trainlog", "lib")
		var bad := "000000" if c1 != "000000" else "111111"
		var res: Array = host.host_pair_finish({"device_id": me.device_id, "proof": SyncPairing.client_proof(bad, begin, st[1].pc_nonce)}, "trainlog", "lib")
		check(res[0] == 403, "wrong code %d rejected" % (i + 1))
	check(new_codes.size() == 1 and host.attempts_left == SyncPairing.CODE_ATTEMPTS, "after 5 wrong codes a new code is made")
	var a := SyncPairing.request_auth(secret, "GET", "/manifest", "".sha256_text(), "100")
	check(a != SyncPairing.request_auth(secret, "GET", "/manifest", "".sha256_text(), "101") and a == SyncPairing.request_auth(secret, "GET", "/manifest", "".sha256_text(), "100"), "request auth covers the timestamp")
	var now := int(Time.get_unix_time_from_system())
	check(SyncPairing.ts_ok(str(now - 299)) and not SyncPairing.ts_ok(str(now - 301)) and not SyncPairing.ts_ok("x"), "timestamps more than 5 min off are rejected")
	check(SyncPairing.safe_label("Isaac's PC: 2") == "Isaac's PC- 2", "peer name safe in file names")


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
