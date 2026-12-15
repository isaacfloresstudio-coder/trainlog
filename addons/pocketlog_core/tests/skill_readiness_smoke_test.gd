extends SceneTree

## PocketSkillReadiness: rules from the real rings tree, evidence from sessions, node states.

const READY := preload("res://addons/pocketlog_core/scripts/skill_readiness.gd")
const TREES := preload("res://addons/pocketlog_core/scripts/skill_tree_catalog.gd")
const CATALOG := preload("res://addons/pocketlog_core/scripts/exercise_catalog_service.gd")
const EXPANSION := preload("res://addons/pocketlog_core/scripts/exercise_catalog_expansion.gd")


func session(date: String, sets: Array) -> Dictionary:
	return {"date":date, "sets":sets}


func hold(id: String, s: int, clean := true) -> Dictionary:
	return {"exercise_id":id, "hold_seconds":s, "reps":null, "attempt_clean":clean}


func reps(id: String, r: int, clean: Variant = true) -> Dictionary:
	return {"exercise_id":id, "reps":r, "hold_seconds":null, "attempt_clean":clean}


func node(tree: Dictionary, id: String) -> Dictionary:
	for n in tree.nodes:
		if n.id == id:
			return n
	return {}


func _initialize() -> void:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://addons/pocketlog_core/data/exercise_catalog.json"))
	var catalog := CATALOG.normalize_catalog(CATALOG.combine_catalog(raw.exercises, EXPANSION.build_records()))
	var by_id := {}
	for e in catalog:
		by_id[e.id] = e
	var tree := TREES.tree_for("rings")
	assert(tree.nodes.size() >= 70)

	# rules
	var adv := node(tree, "rings.frontlever.advanced_tuck")   # "3 x 5-8 s", hard_gate
	var rule := READY.rule_for(adv, by_id)
	assert(rule.hold and rule.sets == 3 and rule.amount == 5 and rule.sessions == 3, "target text + hard gate: %s" % rule)
	var full := READY.rule_for(node(tree, "rings.static.frontlever"), by_id)   # "3-5 s clean hold"
	assert(full.sets == 1 and full.amount == 3 and full.sessions == 2, "single hold target: %s" % full)
	var dip := READY.rule_for(node(tree, "rings.strength.dip"), by_id)           # reps, rank 2, no target
	assert(not dip.hold and dip.sets == 3 and dip.amount == 5, "reps default: %s" % dip)
	var kip := READY.rule_for(node(tree, "rings.transition.kip_support"), by_id)
	assert(kip.amount == 1 and kip.coach, "transitions are single clean reps, coach flagged: %s" % kip)
	for n in tree.nodes:   # every node gets a usable rule
		var r := READY.rule_for(n, by_id)
		assert(int(r.sets) >= 1 and int(r.amount) >= 1, "bad rule for %s" % n.id)

	# evidence
	var id: String = (adv.exercise_ids as Array)[0]
	var sessions := [
		session("2026-11-30", [hold(id, 6), hold(id, 5), hold(id, 4)]),            # 2 at target: not a qualifying day
		session("2026-12-01", [hold(id, 6), hold(id, 5), hold(id, 5)]),            # qualifies
		session("2026-12-02", [hold(id, 7), hold(id, 9, false), hold(id, 6), hold(id, 5)]),  # failed 9 s ignored; qualifies
	]
	var ev := READY.evaluate(adv, rule, sessions)
	assert(ev.days == ["2026-12-01", "2026-12-02"] and ev.best == 7 and not ev.ready and ev.almost, "evidence: %s" % ev)
	assert(ev.progress > 0.66 and ev.progress < 1.0)
	sessions.append(session("2026-12-04", [hold(id, 5), hold(id, 5), hold(id, 5)]))
	assert(READY.evaluate(adv, rule, sessions).ready, "third qualifying day makes a hard-gate node ready")
	# two sessions on the same day count once
	var same_day := [session("2026-12-01", [hold(id, 5), hold(id, 5)]), session("2026-12-01", [hold(id, 5)])]
	assert(READY.evaluate(adv, rule, same_day).days.size() == 1)

	# states
	var unlocks := {}
	var states := READY.states(tree, unlocks, sessions, by_id)
	assert(states["rings.foundation.hang"].state == READY.OPEN, "no prerequisites -> open")
	assert(states["rings.frontlever.advanced_tuck"].state == READY.LOCKED, "prerequisite not confirmed -> locked")
	var chain := READY.unconfirmed_chain(tree, "rings.frontlever.advanced_tuck", unlocks)
	assert(chain.has("rings.frontlever.tuck") and chain.has("rings.foundation.hang") and not chain.has("rings.frontlever.advanced_tuck"), "chain: %s" % [chain])
	assert(chain.find("rings.foundation.hang") < chain.find("rings.frontlever.tuck"), "deepest first")
	for c in chain:
		unlocks[c] = {}
	states = READY.states(tree, unlocks, sessions, by_id)
	assert(states["rings.frontlever.advanced_tuck"].state == READY.READY, "prerequisites confirmed + rule met -> ready: %s" % states["rings.frontlever.advanced_tuck"].state)
	unlocks["rings.frontlever.advanced_tuck"] = {}
	states = READY.states(tree, unlocks, sessions, by_id)
	assert(states["rings.frontlever.advanced_tuck"].state == READY.UNLOCKED)
	assert(states["rings.frontlever.one_leg"].state in [READY.OPEN, READY.ALMOST], "next rung opens")
	print("SKILL_READINESS_PASS")
	quit()
