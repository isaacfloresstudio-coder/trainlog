extends SceneTree
## Writes every built-in exercise's muscle and tendon load weights (after variation and catalog
## adjustments: exactly what the Progress book uses) as JSON.
##   godot --headless --path . -s res://tools/export_load_matrix.gd -- <out.json>

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path := args[0] if args.size() > 0 else "docs/load_matrix.json"
	var rows: Array = []
	var muscles := {}
	var tendons := {}
	for e in LogParse.catalog():
		var pid := str(e.get("profile", ""))
		var row := {"comparison_family": LogBody.family(pid, str(e.name)), "name": str(e.name), "group": str(e.get("group", "")), "kind": str(e.get("kind", "")),
			"measure": str(e.get("measure", "")), "profile": pid, "variation": str(e.get("variation", "")),
			"aliases": e.get("aliases", []), "muscle": {}, "tendon": {}, "evidence": "", "sources": [], "movement": "",
			"ladder": str(e.get("ladder", "")), "step": int(e.get("step", 0)), "rank": e.get("rank", {}), "needs": e.get("needs", []),
			"load_factor": float(e.get("load_factor", 1.0)), "audit": e.get("evidence", {}), "adjust_note": str(e.get("note", ""))}
		if not pid.is_empty():
			var p := LogBody.adjusted(LogBody.profile(pid), e)
			for k in (p.get("muscle_load", {}) as Dictionary):
				var w := float(p.muscle_load[k])
				if w > 0.0:
					row.muscle[k] = snappedf(w, 0.01)
					muscles[k] = true
			for k in (p.get("tendon_load", {}) as Dictionary):
				var w := float(p.tendon_load[k])
				if w > 0.0:
					row.tendon[k] = snappedf(w, 0.01)
					tendons[k] = true
			row.evidence = str(p.get("evidence", ""))
			row.sources = p.get("sources", [])
			row.movement = str(p.get("movement", ""))
			row["bodyweight_fraction"] = LogBody.load_share(e, p)
		rows.append(row)
	var m := muscles.keys()
	m.sort()
	var t := tendons.keys()
	t.sort()
	var doc := {"app": "TrainLog", "version": str(ProjectSettings.get_setting("application/config/version", "")),
		"scale": "0-1 relative involvement weight per working set (1 = a main mover). Planning heuristics, not EMG percentages or measured tissue strain.",
		"muscles": m, "tendons": t, "exercises": rows}
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(doc, "  ", false) + "\n")
	f.close()
	print("LOAD_MATRIX: %d exercises, %d muscles, %d tendons -> %s" % [rows.size(), m.size(), t.size(), out_path])
	quit()
