class_name PocketSkillReadiness
extends RefCounted

## "Looks achievable" hints for skill-tree nodes, from logged sessions. Shared by every suite
## app so PocketLog and PocketLog Fit agree. Nothing here unlocks a node: the user confirms.
##
## Node states:
##   UNLOCKED - the user confirmed it
##   LOCKED   - a prerequisite is not confirmed yet
##   READY    - the rule is met ("looks achievable")
##   ALMOST   - met once, or best clean set >= 80% of the target
##   OPEN     - can be trained, no evidence yet
##
## Rule: <sets> x <amount> clean (hold seconds or reps), in <sessions> separate training days.
## Taken from the node's training_target text ("3 x 8-10 s" -> 3 x 8 s, "3-5 s clean hold" ->
## 1 x 3 s); otherwise holds 3 x 10 s, reps 3 x 8 (rank 1-2) / 5 (3-4) / 3 (5+), swings/transitions/
## dismounts 3 x 1. Two qualifying days, three for hard_gate nodes. Only clean sets count
## (attempt_clean != false); deload sessions count like any other.

const REDIRECTS := preload("res://addons/pocketlog_core/scripts/exercise_id_redirects.gd")

const UNLOCKED := "unlocked"
const LOCKED := "locked"
const READY := "ready"
const ALMOST := "almost"
const OPEN := "open"
const ALMOST_FRACTION := 0.8
const SINGLE_REP_BRANCHES := ["swing", "transition", "dismount"]


static func rule_for(node: Dictionary, catalog_by_id: Dictionary) -> Dictionary:
	var hold := _measures_hold(node, catalog_by_id)
	var rule := {"sets":3, "amount":10 if hold else 5, "hold":hold, "sessions":3 if bool(node.get("hard_gate", false)) else 2,
		"coach":bool(node.get("coach_required", false)), "source":"default"}
	var target := str(node.get("training_target", "")).to_lower()
	var sets_x := RegEx.create_from_string("(\\d+)\\s*(?:-\\s*\\d+\\s*)?x\\s*(\\d+)")
	var single := RegEx.create_from_string("^(\\d+)(?:\\s*-\\s*\\d+)?\\s*s")
	var m := sets_x.search(target)
	if m != null:
		rule.sets = int(m.get_string(1))
		rule.amount = int(m.get_string(2))
		rule.source = "target"
	else:
		m = single.search(target)
		if m != null:
			rule.sets = 1
			rule.amount = int(m.get_string(1))
			rule.source = "target"
	if rule.source == "default" and not hold:
		var rank := int(node.get("difficulty_rank", 0) if node.get("difficulty_rank") != null else 0)
		if str(node.get("branch", "")) in SINGLE_REP_BRANCHES:
			rule.amount = 1
		elif rank >= 5:
			rule.amount = 3
		elif rank <= 2:
			rule.amount = 8
	rule["text"] = "%d x %d%s clean, on %d days" % [rule.sets, rule.amount, "s" if hold else (" rep" if rule.amount == 1 else " reps"), rule.sessions]
	if rule.sets == 1:
		rule.text = "%d%s clean, on %d days" % [rule.amount, "s hold" if hold else " reps", rule.sessions]
	return rule


static func _measures_hold(node: Dictionary, catalog_by_id: Dictionary) -> bool:
	for id in _exercise_ids(node):
		if catalog_by_id.has(id):
			return str(catalog_by_id[id].get("measurement_mode", "reps")) == "hold_seconds"
	return str(node.get("training_target", "")).to_lower().contains(" s")


static func _exercise_ids(node: Dictionary) -> Array:
	var ids: Array = []
	for id in node.get("exercise_ids", []):
		ids.append(REDIRECTS.canonical(str(id)))
	if ids.is_empty() and not str(node.get("exercise_id", "")).is_empty():
		ids.append(REDIRECTS.canonical(str(node.exercise_id)))
	return ids


## Evidence for one node: qualifying days, best clean amount, and a 0..1 progress value.
static func evaluate(node: Dictionary, rule: Dictionary, sessions: Array) -> Dictionary:
	var ids := _exercise_ids(node)
	var key := "hold_seconds" if bool(rule.hold) else "reps"
	var good_by_day := {}      # date -> clean sets at target that day
	var best := 0
	for session_variant in sessions:
		if not session_variant is Dictionary:
			continue
		var date := str(session_variant.get("date", ""))
		for set_variant in session_variant.get("sets", []):
			if not set_variant is Dictionary or not ids.has(REDIRECTS.canonical(str(set_variant.get("exercise_id", "")))):
				continue
			if set_variant.get("attempt_clean") == false:
				continue
			var amount := int(set_variant.get(key, 0) if set_variant.get(key) != null else 0)
			best = maxi(best, amount)
			if amount >= int(rule.amount):
				good_by_day[date] = int(good_by_day.get(date, 0)) + 1
	var days: Array = []
	var best_partial := 0.0
	for date in good_by_day:
		if int(good_by_day[date]) >= int(rule.sets):
			days.append(date)
		else:
			best_partial = maxf(best_partial, float(good_by_day[date]) / float(rule.sets))
	days.sort()
	var needed := int(rule.sessions)
	var partial := maxf(best_partial, minf(float(best) / float(rule.amount), 1.0) * 0.5) if days.size() < needed else 0.0
	var progress := clampf((float(days.size()) + partial) / float(needed), 0.0, 1.0)
	return {"days":days, "best":best, "ready":days.size() >= needed, "progress":progress,
		"almost":days.size() < needed and (days.size() >= 1 or float(best) >= ALMOST_FRACTION * float(rule.amount))}


## State of every node. `unlocks` = {node_id: {...}} of confirmed nodes.
static func states(tree: Dictionary, unlocks: Dictionary, sessions: Array, catalog_by_id: Dictionary) -> Dictionary:
	var result := {}
	for node_variant in tree.get("nodes", []):
		var node: Dictionary = node_variant
		var id := str(node.get("id", ""))
		var rule := rule_for(node, catalog_by_id)
		var evidence := evaluate(node, rule, sessions)
		var missing: Array = []
		for prerequisite in node.get("prerequisites", []):
			if not unlocks.has(str(prerequisite)):
				missing.append(str(prerequisite))
		var state := OPEN
		if unlocks.has(id):
			state = UNLOCKED
		elif not missing.is_empty():
			state = LOCKED
		elif evidence.ready:
			state = READY
		elif evidence.almost:
			state = ALMOST
		result[id] = {"state":state, "rule":rule, "evidence":evidence, "missing":missing}
	return result


## Every unconfirmed prerequisite (recursively) of a node, deepest first - confirming a node
## also confirms these, so the tree never shows a confirmed skill above a locked one.
static func unconfirmed_chain(tree: Dictionary, node_id: String, unlocks: Dictionary) -> Array:
	var by_id := {}
	for node in tree.get("nodes", []):
		by_id[str(node.get("id", ""))] = node
	var chain: Array = []
	_collect(by_id, node_id, unlocks, chain, {})
	chain.erase(node_id)
	return chain


static func _collect(by_id: Dictionary, id: String, unlocks: Dictionary, chain: Array, seen: Dictionary) -> void:
	if seen.has(id) or unlocks.has(id) or not by_id.has(id):
		return
	seen[id] = true
	for prerequisite in by_id[id].get("prerequisites", []):
		_collect(by_id, str(prerequisite), unlocks, chain, seen)
	chain.append(id)
