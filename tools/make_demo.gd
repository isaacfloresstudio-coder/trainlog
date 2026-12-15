extends SceneTree

## A sample library for screenshots: godot --headless --path . -s res://tools/make_demo.gd -- <dir>
## Two weeks of training (sample data), the Pull day routine and a note in Scratch.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := args[0] if args.size() > 0 else OS.get_user_data_dir().path_join("demo")
	if DirAccess.dir_exists_absolute(dir):
		OS.move_to_trash(dir)
	var s := LogStore.new(dir)
	s.load_all()
	var training: Dictionary = s.books.filter(func(b): return str(b.kind) == "journal")[0]
	var routines: Dictionary = s.books.filter(func(b): return str(b.kind) == "routines")[0]
	var pull := s.create_page(routines, "Pull day")
	pull.body = "[Pull]\nFront lever adv tuck  5x10s\nRing row  3x12 @ +10kg  t3-1-1\nRing pull-up  3x8\n\n[Core]\nL-sit  3x12s"
	s.save_page(routines, pull)
	var push := s.create_page(routines, "Push + legs")
	push.body = "[Push]\nRing dip  3x10 @ +5kg\nRing push-up  3x15\n\n[Legs]\nPistol squat  3x6/side\nNordic curl  3x5\nSingle-leg calf raise  3x15/side"
	s.save_page(routines, push)
	var now := Time.get_unix_time_from_system()
	var days := [
		[13, "Pull day", "[Pull]\nFront lever adv tuck  5x8s\nRing row  3x12 @ +7.5kg  t3-1-1\nRing pull-up  8, 7, 6\n\n[Core]\nL-sit  12s, 10s, 9s"],
		[12, "Push + legs", "[Push]\nRing dip  3x10\nRing push-up  15, 14, 12\n\n[Legs]\nPistol squat  3x5/side\nNordic curl  3x4\nSingle-leg calf raise  3x15/side"],
		[10, "Pull day", "[Pull]\nFront lever adv tuck  5x9s\nRing row  3x12 @ +10kg  t3-1-1\nRing pull-up  8, 8, 6\n\n[Core]\nL-sit  12s, 11s, 10s"],
		[9, "Push + legs", "[Push]\nRing dip  3x10 @ +2.5kg\nRing push-up  3x15\n\n[Legs]\nPistol squat  3x6/side\nNordic curl  3x5\nSingle-leg calf raise  3x15/side"],
		[6, "Pull day", "[Pull]\nFront lever adv tuck  5x10s\nRing row  3x12 @ +10kg  t3-1-1\nRing pull-up  3x8\n- left elbow a bit cranky, keep row tempo slow\n\n[Core]\nL-sit  14s, 12s, 12s"],
		[5, "Push + legs", "[Push]\nRing dip  3x10 @ +5kg\nRing push-up  3x15\n\n[Legs]\nPistol squat  3x6/side\nNordic curl  3x5 rest 2:30\nBack squat  5x5 @ 185lb"],
		[1, "Push + legs", "[Push]\nRing dip  3x10 @ +5kg\nRing push-up  16, 15, 15\n\n[Legs]\nPistol squat  3x6/side\nNordic curl  5, 5, 4f\nBack squat  5x5 @ 195lb"],
	]
	for d in days:
		var date := Time.get_date_string_from_unix_time(int(now) - int(d[0]) * 86400)
		var p := s.open_journal_day(training, date)
		p.body = d[2]
		p["routine"] = d[1]
		s.save_page(training, p)
	# today: started from last Pull day, two lines done, the rest still planned
	var today := s.open_journal_day(training, Time.get_date_string_from_system())
	today.body = "[Pull]\nFront lever adv tuck  5x10s\nRing row  3x12 @ +12.5kg  t3-1-1\nRing pull-up  8, 8, 6f\n- left elbow fine today\n\n[Core]\nL-sit  14s, 12s, 12s\nRing dip"
	today["routine"] = "Pull day"
	today["planned"] = JSON.stringify(["L-sit  14s, 12s, 12s"])
	s.save_page(training, today)
	var scratch := s.find_book(LogStore.SCRAPS_ID)
	var sp := s.load_page(scratch, str(scratch.pages[0].id))
	sp.body = "Try false grip on rows next block\nBuy chalk + new straps"
	s.save_page(scratch, sp)
	s.state.recent = []
	s.touch_recent(training.id, str(today.id))
	s.save_state()
	print("DEMO ", dir)
	quit()
