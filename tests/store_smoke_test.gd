extends SceneTree

## LogStore: books/pages on disk round-trip, renames, reorder, trash, atomic save, hand-added files.

var failed := false


func check(cond: bool, what: String) -> void:
	if not cond:
		failed = true
		push_error("FAIL: " + what)
		print("FAIL: ", what)


func _initialize() -> void:
	var root := OS.get_user_data_dir().path_join("store_test_%d" % Time.get_ticks_usec())
	var s := LogStore.new(root)
	s.load_all()
	check(s.books.map(func(x): return x.title) == ["Training", "Notes", "Progress", "Routines"], "fresh shelf: Training, Notes, Progress, then programs: %s" % [s.books.map(func(x): return x.title)])
	var titles: Array = s.books.map(func(x): return str(x.title))
	check(titles.has("Training") and titles.has("Routines"), "a new library starts with Training and Routines: %s" % [titles])
	for x in s.books:
		if str(x.title) == "Training":
			check(str(x.kind) == "journal", "Training is a training log (journal kind)")
		if str(x.title) == "Routines":
			check(str(x.kind) == "routines" and x.pages.size() == 1, "Routines has the example routine")
	var s_again := LogStore.new(root)
	s_again.load_all()
	check(s_again.books.size() == 4, "starter books are made once")
	var nb0 := s.find_book(LogStore.SCRAPS_ID)
	check(nb0.pages.size() == 1, "Notes has its quick page")
	check(str(nb0.title) == "Notes" and str(nb0.folder).get_file() == "Notes"
		and FileAccess.file_exists(str(nb0.folder).path_join("Scratch.md")), "the notes book is Notes; its quick page is Scratch")
	check(s.book_of_kind("journal").title == "Training" and s.book_of_kind("routines").title == "Routines" and s.book_of_kind("notes").id == LogStore.SCRAPS_ID, "one book of each kind")
	check(not s.trash_book(s.book_of_kind("journal")) and not s.trash_book(s.book_of_kind("notes")), "Training and Notes can't be trashed")
	var prog := s.create_book("Temp program", "routines")
	check(s.trash_book(prog) and s.find_book(prog.id).is_empty(), "a program can be trashed")

	# (the notes book stands in for any book below: renamed to an unsafe title)
	var book := s.find_book(LogStore.SCRAPS_ID)
	s.update_book(book, "Night Drive: Vol 1?", "notes", 2, "album")
	check(DirAccess.dir_exists_absolute(root.path_join("Night Drive- Vol 1-")), "book folder name is Windows-safe")
	var page := s.create_page(book, "Streetlights")
	page.body = "[Verse 1]\nStreetlights hum like they know my name\n---\nnot front matter\n# not a title"
	page.status = "draft"
	check(s.save_page(book, page), "save page")
	check(not FileAccess.file_exists(root.path_join("Night Drive- Vol 1-/Streetlights.md.tmp")), "no tmp left after atomic save")
	var again := s.load_page(book, page.id)
	check(again.body == page.body, "body round-trips (with --- and # lines inside)")
	check(again.status == "draft" and again.title == "Streetlights", "status/title round-trip")

	# Second save over an existing file (rename-over path on Windows)
	page.body += "\nEvery window holds a different flame"
	check(s.save_page(book, page), "second save")
	check(s.load_page(book, page.id).body.ends_with("flame"), "second save content")

	# Rename = file rename, id kept
	page.title = "Streetlights Hum"
	s.save_page(book, page)
	check(FileAccess.file_exists(str(book.folder).path_join("Streetlights Hum.md")), "rename moves the file")
	check(not FileAccess.file_exists(str(book.folder).path_join("Streetlights.md")), "old file gone after rename")
	check(s.load_page(book, page.id).title == "Streetlights Hum", "renamed page loads by id")

	# Same title twice -> unique files
	var p2 := s.create_page(book, "Streetlights Hum")
	check(p2.file == "Streetlights Hum (2).md", "duplicate title gets (2): %s" % p2.file)
	var p3 := s.create_page(book, "Static", 0)
	check(book.pages[0].id == p3.id, "insert at index")
	s.move_page(book, p3.id, 2)
	check(book.pages[2].id == p3.id, "move page")

	# Reload from disk: order, kinds, notes survive
	var s2 := LogStore.new(root)
	s2.load_all()
	var b2 := s2.find_book(book.id)
	check(not b2.is_empty() and b2.title == "Night Drive: Vol 1?" and b2.note == "album" and int(b2.colour) == 2, "book survives reload")
	check(b2.pages.map(func(p): return p.id) == book.pages.map(func(p): return p.id), "page order survives reload")
	check(s2.books[1].id == LogStore.SCRAPS_ID, "Notes stays second")
	check(s2.books.size() == 4, "still four books")
	check(s2.state.last_page == page.id, "last page remembered")

	# A file dropped into the folder by hand joins the book
	LogStore.write_atomic(str(b2.folder).path_join("From Obsidian.md"), "Just some lines\nno front matter")
	var s3 := LogStore.new(root)
	s3.load_all()
	var b3 := s3.find_book(book.id)
	var hand: Array = b3.pages.filter(func(p): return p.file == "From Obsidian.md")
	check(hand.size() == 1, "hand-added .md joins the book")
	if hand.size() == 1:
		var hp := s3.load_page(b3, hand[0].id)
		check(hp.title == "From Obsidian" and hp.body.begins_with("Just some lines"), "hand-added page title/body")

	# Summary + word count ignore [tags]
	var sum := s3.page_summary(b3, s3.page_entry(b3, page.id))
	check(sum.first == "Streetlights hum like they know my name", "summary first line skips tags: %s" % sum.first)
	check(LogStore.word_count("[Verse]\none two three\nfour") == 4, "word count")

	# Move to another book, trash page, trash book
	var other := s3.create_book("Open Mic")
	check(s3.move_page_to_book(b3, p2.id, other), "move page to another book")
	check(s3.load_page(other, p2.id).title == "Streetlights Hum", "moved page keeps title")
	check(s3.trash_page(other, p2.id), "trash page")
	check(other.pages.is_empty() and DirAccess.get_files_at(root.path_join(".trash/Open Mic")).size() == 1, "trashed page is moved, not erased")
	check(s3.trash_book(other), "trash book")
	check(s3.find_book(other.id).is_empty() and not DirAccess.dir_exists_absolute(root.path_join("Open Mic")), "trashed book leaves the shelf")
	check(not s3.trash_book(s3.find_book(LogStore.SCRAPS_ID)), "Scraps can't be trashed")

	# Book rename renames the folder
	s3.update_book(b3, "Night Drive", "notes", 3, "")
	check(str(b3.folder).get_file() == "Night Drive" and FileAccess.file_exists(str(b3.folder).path_join("book.json")), "book rename moves folder")

	# --- Phase 3: history, search, journal, .logbook --------------------------------
	var hp := s3.create_page(b3, "History Test")
	hp.body = "line one\nline two"
	s3.save_page(b3, hp)
	check(s3.snapshot(b3, hp.id) != "", "first snapshot written")
	check(s3.snapshot(b3, hp.id) == "", "identical snapshot skipped")
	hp.body = "line one\nline 2\nline three"
	s3.save_page(b3, hp)
	OS.delay_msec(20)   # same second: order must still be newest first
	s3.snapshot(b3, hp.id)
	var hist := s3.history(b3, hp.id)
	check(hist.size() == 2 and LogStore._parse_page(LogStore.read_text(hist[0].path)).body.ends_with("line three"), "history newest first, even within one second: %s" % [hist.map(func(h): return str(h.path).get_file())])
	check(LogStore.diff_lines("line one\nline two", "line one\nline 2\nline three") == [[" ", "line one"], ["-", "line two"], ["+", "line 2"], ["+", "line three"]], "line diff")
	var restored := s3.restore(b3, hp.id, hist[1].path)
	check(restored.body == "line one\nline two", "restore brings the old text back")
	check(s3.history(b3, hp.id).size() == 2, "restore snapshots the current text first (already saved = skipped dup)")
	for i in 35:
		hp = s3.load_page(b3, hp.id)
		hp.body = "v%d" % i
		s3.save_page(b3, hp)
		s3._snapshot_at(b3, hp.id, 2000000000.9995)
	var retained := s3.history(b3, hp.id)
	for i in retained.size():
		check(s3._parse_page(s3.read_text(retained[i].path)).body == "v%d" % (34 - i), "burst snapshot order %d" % i)
	check(s3.history(b3, hp.id).size() == LogStore.HISTORY_KEEP, "history keeps the last %d (got %d)" % [LogStore.HISTORY_KEEP, s3.history(b3, hp.id).size()])

	var found := s3.search("HUM like")
	check(found.size() == 1 and found[0].title == "Streetlights Hum" and found[0].line == 1 and found[0].column == 13, "search finds line + column: %s" % [found])
	check(s3.search("x").is_empty(), "search needs 2+ letters")

	var j := s3.create_book("Journal", "journal")
	var day := s3.open_journal_day(j, "2026-12-04")
	check(day.title == "2026-12-04" and str(day.get("date", "")) == "2026-12-04", "journal day page")
	check(s3.open_journal_day(j, "2026-12-04").id == day.id, "same day reopens the same page")
	s3.open_journal_day(j, "2026-12-05")
	check(j.pages[0].file == "2026-12-05.md", "journal pages newest first")
	day.body = "wrote today"
	s3.save_page(j, day)
	check(s3.journal_days(j).keys() == ["2026-12-04"], "journal_days lists days with writing")

	# .logbook round trip into a second library, then an update
	var pack := root.path_join("nd.logbook")
	check(s3.export_book(b3, pack), "export .logbook")
	var other_root := root + "_pc2"
	var pc2 := LogStore.new(other_root)
	pc2.load_all()
	var r1 := pc2.import_book(pack)
	var nb := pc2.find_book(b3.id)
	var with_text: int = b3.pages.filter(func(e): return not str(s3.load_page(b3, str(e.id)).body).strip_edges().is_empty()).size()
	check(r1.ok and r1.added == with_text and not nb.is_empty() and nb.title == "Notes", "import onto a new PC: pages with text join its Notes (not renamed): %s" % r1)
	check(pc2.load_page(nb, page.id).body == s3.load_page(b3, page.id).body, "imported page text")
	check(pc2.history(nb, hp.id).size() == LogStore.HISTORY_KEEP, "history travels in the pack")
	var p2edit := pc2.load_page(nb, page.id)
	OS.delay_msec(1100)
	p2edit.body += "\nedited on PC 2"
	pc2.save_page(nb, p2edit)
	var local_only := pc2.create_page(nb, "Only On PC 2")
	local_only.body = "written on PC 2"
	pc2.save_page(nb, local_only)
	var pack2 := other_root.path_join("back.logbook")
	pc2.export_book(nb, pack2)
	var r2 := s3.import_book(pack2)
	check(r2.ok and r2.updated >= 1 and r2.added == 1, "import back updates newer pages + adds new: %s" % r2)
	check(s3.load_page(b3, page.id).body.ends_with("edited on PC 2"), "newer page from the pack wins")
	check(not s3.page_entry(b3, local_only.id).is_empty(), "page only in the pack is added")
	check(DirAccess.get_directories_at(root.path_join(".backups")).size() == 1, "book backed up before the update")
	check(not s3.import_book(root.path_join("missing.logbook")).ok, "bad path fails cleanly")

	# --- one book per kind: extra books (older versions, hand-copied folders) merge on load
	var mroot := root + "_merge"
	var m := LogStore.new(mroot)
	m.load_all()
	var tr := m.book_of_kind("journal")
	var d1 := m.open_journal_day(tr, "2026-12-01")
	d1.body = "Ring dip 3x8"
	m.save_page(tr, d1)
	var extra := m.create_book("Gym", "journal")
	var e1 := m.open_journal_day(extra, "2026-12-01")
	e1.body = "Bench press 3x5 @ 100kg"
	m.save_page(extra, e1)
	var e2 := m.open_journal_day(extra, "2026-12-02")
	e2.body = "Deadlift 5x3 @ 160kg"
	m.save_page(extra, e2)
	var xr := m.create_book("More Routines", "routines")
	var xp := m.create_page(xr, "Leg day")
	xp.body = "Back squat 3x5"
	m.save_page(xr, xp)
	var xn := m.create_book("Ideas", "notes")
	m.create_page(xn, "Gear list")
	var m2 := LogStore.new(mroot)
	m2.load_all()
	var mt: Array = m2.books.map(func(b): return b.title)
	check(mt.slice(0, 3) == ["Training", "Notes", "Progress"] and mt.size() == 5 and mt.has("Routines") and mt.has("More Routines"), "extra Training/Notes merge; programs stay their own books: %s" % [mt])
	var t2 := m2.book_of_kind("journal")
	var dec1 := m2.load_page(t2, str(m2.journal_entry(t2, "2026-12-01").id))
	check(dec1.body == "Ring dip 3x8\n\n[From Gym]\nBench press 3x5 @ 100kg", "a day in both: the other book's lines join under [From Gym]: %s" % JSON.stringify(dec1.body))
	check(not m2.journal_entry(t2, "2026-12-02").is_empty(), "a day only in the extra book moves over")
	var mr: Dictionary = m2.books.filter(func(b): return b.title == "More Routines")[0]
	check(m2.load_page(mr, str(mr.pages[0].id)).title == "Leg day", "a program keeps its routines")
	check(m2.book_of_kind("notes").pages.any(func(e): return m2.load_page(m2.book_of_kind("notes"), str(e.id)).title == "Gear list"), "notes move into Notes")
	check(DirAccess.get_directories_at(mroot.path_join(".trash")).size() == 2, "emptied books go to .trash, not erased")
	# a training book from someone else's library merges by date
	var other_lib := root + "_friend"
	var f := LogStore.new(other_lib)
	f.load_all()
	var ft := f.book_of_kind("journal")
	var fd := f.open_journal_day(ft, "2026-12-02")
	fd.body = "Pull-up 3x5"
	f.save_page(ft, fd)
	var fpack := other_lib.path_join("friend.logbook")
	f.export_book(ft, fpack)
	var ri := m2.import_book(fpack)
	var dec2 := m2.load_page(t2, str(m2.journal_entry(t2, "2026-12-02").id))
	check(ri.ok and m2.books.size() == 5 and dec2.body.contains("Deadlift") and dec2.body.contains("[From Training]\nPull-up 3x5"), "importing another library's Training merges by date, no new book: %s / %s" % [ri, JSON.stringify(dec2.body)])
	check(m2.import_book(fpack).kept >= 1 and m2.load_page(t2, str(m2.journal_entry(t2, "2026-12-02").id)).body.count("Pull-up") == 1, "importing it twice doesn't double the day")

	# a program from someone else joins the shelf as its own book
	var fp := f.create_book("Friend's 5x5", "routines")
	var fpage := f.create_page(fp, "Day A")
	fpage.body = "Back squat 5x5 @ 100kg"
	f.save_page(fp, fpage)
	var ppack := other_lib.path_join("program.logbook")
	f.export_book(fp, ppack)
	var rp := m2.import_book(ppack)
	check(rp.ok and m2.books.size() == 6 and m2.books.any(func(b): return b.title == "Friend's 5x5" and b.kind == "routines"), "an imported program is its own book: %s" % [m2.books.map(func(b): return b.title)])

	print("LOG_STORE_FAIL" if failed else "LOG_STORE_PASS")
	quit(1 if failed else 0)
