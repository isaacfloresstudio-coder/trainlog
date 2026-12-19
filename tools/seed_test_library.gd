extends SceneTree
## Seeds a phone test library: godot --headless --path . -s res://tools/seed_test_library.gd -- <dir>
## (A few days of history, today's workout with a counted compound, routines from the examples.)

func _initialize() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	var st := LogStore.new(dir)
	st.load_all()
	var tr := st.book_of_kind("journal")
	var today := Time.get_date_string_from_system()
	var days := [
		[LogIndex.add_days(today, -9), "Bodyweight 80kg\n[Warm-up]\nScapular pull-ups 2x8\n\n[Push]\nRing dip 3x8 @ +5kg\nBulgarian ring dip 3x5\n\n[Pull]\nPull-up 4x6\nFront lever row (L-sit) 3x4\n\n[Core]\nL-sit 3x10s"],
		[LogIndex.add_days(today, -6), "[Warm-up]\nScapular pull-ups 2x8\n\n[Compound] 4x1\nMuscle-up 1\nL-sit RTO support 4s\nBulgarian ring dip 1 (4s hold)\n\n[Legs]\nPistol Squat 3x5 (2s hold) @ +10kg"],
		[LogIndex.add_days(today, -2), "Bodyweight 79.6kg\n[Push]\nRing dip 3x8 @ +7.5kg RPE 8\n\n[Pull]\nPull-up 4x7\nRing row 3x12 @ +10kg\n\"Elbows felt good\""],
		[today, "[Warm-up]\nScapular pull-ups 2x8\n\n[Compound] 5x1\nMuscle-up 1\nL-sit RTO support 5s\nBulgarian ring dip 1 (5s hold)\n\n[Push]\nRing dip 3x8 @ +10kg\n\n[Pull]\nFront lever row (L-sit) 3x5\nPull-up 4x6 @ +5kg\n\n[Core]\nL-sit 3x10s"],
	]
	for d in days:
		var p := st.open_journal_day(tr, d[0])
		p.body = d[1]
		st.save_page(tr, p)
	st.save_state()
	print("SEEDED ", dir)
	quit()
