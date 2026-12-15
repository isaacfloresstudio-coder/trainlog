extends SceneTree

## PocketSetRecord: the one set shape every suite app writes.

const SET := preload("res://addons/pocketlog_core/scripts/set_record.gd")
const PROGRESSION := preload("res://addons/pocketlog_core/scripts/progression_service.gd")

const KEYS := ["exercise_id", "plan_uid", "exercise_name_snapshot", "progression_family", "progression_rank",
	"difficulty_snapshot", "set_number", "measurement_mode", "reps", "hold_seconds", "pause_seconds",
	"external_load_kg", "load_display_unit", "rpe", "rir", "tempo", "tempo_seconds_per_rep", "rom", "notes",
	"tags", "xp_snapshot", "attempt_clean", "block_group", "grip", "training_load_estimate"]


func _initialize() -> void:
	var hold_ex := {"id":"tuck_front_lever", "name":"Tuck Front Lever", "measurement_mode":"hold_seconds",
		"rpg_stats":{"strength":6, "control":7, "tendon":6}}
	var r := SET.build(hold_ex, 3, {"hold_seconds":12, "rpe":8.0, "attempt_clean":true, "grip":"false_grip", "tags":"#Rings, ring work,rings"})
	for key in KEYS:
		assert(r.has(key), "set record is missing " + key)
	assert(r.set_number == 3 and r.hold_seconds == 12 and r.reps == null and r.pause_seconds == null)
	assert(r.xp_snapshot == PROGRESSION.calculate_set_xp(hold_ex, 12.0, 8.0, 0.0), "XP must come from the shared formula")
	assert(r.tags == ["rings", "ring-work"], "tags are normalised and unique: %s" % [r.tags])
	assert(r.grip == "false_grip" and r.block_group == null and r.attempt_clean == true)
	var reps := SET.build({"id":"ring_dip", "measurement_mode":"reps", "rpg_stats":{"strength":5}}, 1, {"reps":8, "external_load_kg":10.0})
	assert(reps.reps == 8 and reps.hold_seconds == null and reps.grip == null and reps.attempt_clean == null)
	assert(reps.xp_snapshot == PROGRESSION.calculate_set_xp({"rpg_stats":{"strength":5}, "measurement_mode":"reps"}, 8.0, 7.0, 10.0))
	# tempo: down/up seconds -> seconds per rep + "down-pause-up" text; default when not given
	var dip := {"id":"ring_dip", "measurement_mode":"reps", "rpg_stats":{"strength":5}}
	var slow := SET.build(dip, 1, {"reps":5, "eccentric_seconds":3, "pause_seconds":1, "concentric_seconds":1})
	assert(slow.tempo == "3-1-1" and slow.tempo_seconds_per_rep == 4.0 and slow.pause_seconds == 1, "tempo: %s" % slow.tempo)
	assert(slow.eccentric_seconds == 3 and slow.concentric_seconds == 1)
	assert(is_equal_approx(float(slow.training_load_estimate.get("time_under_tension_seconds", 25.0)), 25.0), "5 x (4 + 1) s under tension")
	var plain := SET.build(dip, 1, {"reps":5})
	assert(plain.tempo_seconds_per_rep == 4.0 and plain.eccentric_seconds == null, "no tempo -> 4 s/rep default, not 0")
	print("SET_RECORD_PASS")
	quit()
