extends RefCounted

const CATALOG_PATH := "res://addons/pocketlog_core/data/hobby_skill_trees.json"
const ALLOWED_EDGE_TYPES := ["recommended", "related", "alternative"]


static func load_catalog() -> Dictionary:
	var file := FileAccess.open(CATALOG_PATH, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed.get("trees", {}) if parsed is Dictionary else {}


static func tree_for(hobby_id: String) -> Dictionary:
	return load_catalog().get(hobby_id, {})


static func validate_tree(tree: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	var ids: Dictionary = {}
	for node_variant in tree.get("nodes", []):
		var node: Dictionary = node_variant
		var node_id := str(node.get("id", ""))
		if node_id.is_empty():
			errors.append("Node is missing an id.")
		elif ids.has(node_id):
			errors.append("Duplicate node id: %s" % node_id)
		ids[node_id] = true
	for node_variant in tree.get("nodes", []):
		var node: Dictionary = node_variant
		for prerequisite in node.get("prerequisites", []):
			if not ids.has(str(prerequisite)):
				errors.append("%s references missing prerequisite %s" % [node.get("id", "node"), prerequisite])
		for edge_variant in node.get("edges", []):
			if edge_variant is not Dictionary:
				errors.append("%s has a malformed typed edge." % node.get("id", "node"))
				continue
			var edge: Dictionary = edge_variant
			var edge_type := str(edge.get("type", ""))
			var target_id := str(edge.get("target_id", ""))
			if edge_type not in ALLOWED_EDGE_TYPES:
				errors.append("%s uses unsupported edge type %s" % [node.get("id", "node"), edge_type])
			if not ids.has(target_id):
				errors.append("%s references missing %s target %s" % [node.get("id", "node"), edge_type, target_id])
	var layout: Dictionary = tree.get("layout", {})
	for node_id in layout:
		if not ids.has(str(node_id)):
			errors.append("Layout references missing node %s" % node_id)
	if not layout.is_empty():
		for node_id in ids:
			if not layout.has(node_id):
				errors.append("Authored layout is missing node %s" % node_id)
	var visiting: Dictionary = {}
	var visited: Dictionary = {}
	for node_id in ids:
		_validate_required_path(str(node_id), tree.get("nodes", []), visiting, visited, errors)
	return errors


static func _validate_required_path(node_id: String, nodes: Array, visiting: Dictionary, visited: Dictionary, errors: PackedStringArray) -> void:
	if visited.has(node_id):
		return
	if visiting.has(node_id):
		errors.append("Required-prerequisite cycle reaches %s" % node_id)
		return
	visiting[node_id] = true
	var node: Dictionary = {}
	for candidate_variant in nodes:
		var candidate: Dictionary = candidate_variant
		if str(candidate.get("id", "")) == node_id:
			node = candidate
			break
	for prerequisite in node.get("prerequisites", []):
		_validate_required_path(str(prerequisite), nodes, visiting, visited, errors)
	visiting.erase(node_id)
	visited[node_id] = true
