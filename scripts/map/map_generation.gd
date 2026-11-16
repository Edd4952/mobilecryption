extends RefCounted
class_name MapGeneration

const NODE_TYPES_PATH := "res://data/nodetypes.json"

const CARD_COLLECTION_IDS := ["newcard", "newcardCost", "newcardClass"]
const MISC_UPGRADE_IDS := ["campfire", "sacrifice", "trinket", "totem"]

const CONNECTION_TYPES := [
	"1-x",
	"x-1",
	"22straight",
	"22divergeleft",
	"22divergeright",
	"32convergeleft",
	"32convergeright",
	"23divergeleft",
	"23divergeright",
	"33straight",
	"33divergeleft",
	"33divergeright",
]

static var _node_list: Array = []
static var _node_by_id: Dictionary = {}
static var _break_node_pools: Dictionary = {}


static func _ensure_loaded() -> bool:
	if not _node_list.is_empty():
		return true

	if not FileAccess.file_exists(NODE_TYPES_PATH):
		push_error("MapGeneration: missing %s" % NODE_TYPES_PATH)
		return false

	var parsed = JSON.parse_string(FileAccess.get_file_as_string(NODE_TYPES_PATH))
	if typeof(parsed) != TYPE_ARRAY or parsed.is_empty():
		push_error("MapGeneration: nodetypes.json must be a non-empty array")
		return false

	for node in parsed:
		if (
			typeof(node) != TYPE_DICTIONARY
			or typeof(node.get("id")) != TYPE_STRING
			or str(node.get("id")).is_empty()
		):
			push_error("MapGeneration: each node must have a non-empty string id")
			return false

	_node_list = parsed
	_node_by_id.clear()
	_break_node_pools = {
		"card-collection": [],
		"misc-upgrade": [],
	}

	for node in _node_list:
		var node_id := str(node.get("id", ""))
		_node_by_id[node_id] = node
		if node_id in CARD_COLLECTION_IDS:
			_break_node_pools["card-collection"].append(node)
		elif node_id in MISC_UPGRADE_IDS:
			_break_node_pools["misc-upgrade"].append(node)

	if (
		_break_node_pools["card-collection"].size() < 3
		or _break_node_pools["misc-upgrade"].size() < 3
	):
		push_error("MapGeneration: node pools must each contain at least 3 nodes")
		_node_list.clear()
		_node_by_id.clear()
		_break_node_pools.clear()
		return false

	return true


static func _indices(count: int) -> Array:
	var result: Array = []
	for i in count:
		result.append(i)
	return result


static func resolve_connection(type: String, from_count: int, to_count: int):
	match type:
		"1-x":
			if from_count != 1 or to_count < 1:
				return null
			return [_indices(to_count)]
		"x-1":
			if to_count != 1:
				return null
			var targets: Array = []
			for _i in from_count:
				targets.append([0])
			return targets
		"22straight":
			return [[0], [1]] if from_count == 2 and to_count == 2 else null
		"22divergeleft":
			return [[0, 1], [1]] if from_count == 2 and to_count == 2 else null
		"22divergeright":
			return [[0], [0, 1]] if from_count == 2 and to_count == 2 else null
		"32convergeleft":
			return [[0], [0], [1]] if from_count == 3 and to_count == 2 else null
		"32convergeright":
			return [[0], [1], [1]] if from_count == 3 and to_count == 2 else null
		"23divergeleft":
			return [[0, 1], [2]] if from_count == 2 and to_count == 3 else null
		"23divergeright":
			return [[0], [1, 2]] if from_count == 2 and to_count == 3 else null
		"33straight":
			return [[0], [1], [2]] if from_count == 3 and to_count == 3 else null
		"33divergeleft":
			return [[0], [0, 1], [1, 2]] if from_count == 3 and to_count == 3 else null
		"33divergeright":
			return [[0, 1], [1, 2], [2]] if from_count == 3 and to_count == 3 else null
		_:
			return null


static func _random_int(min_value: int, max_value: int) -> int:
	return randi_range(min_value, max_value)


static func _pick_random(items: Array):
	if items.is_empty():
		return null
	return items[_random_int(0, items.size() - 1)]


static func _shuffle(items: Array) -> Array:
	var cloned := items.duplicate()
	for i in range(cloned.size() - 1, 0, -1):
		var swap_index := _random_int(0, i)
		var tmp = cloned[i]
		cloned[i] = cloned[swap_index]
		cloned[swap_index] = tmp
	return cloned


static func _find_node(node_id: String, fallback_index: int) -> Dictionary:
	if _node_by_id.has(node_id):
		return _node_by_id[node_id]
	if fallback_index >= 0 and fallback_index < _node_list.size():
		return _node_list[fallback_index]
	return {}


static func _get_random_break_nodes(count: int, category: String) -> Array:
	var pool: Array = _break_node_pools.get(category, [])
	return _shuffle(pool).slice(0, count)


static func _get_random_connection_type(from_count: int, to_count: int) -> String:
	var compatible: Array = []
	for type in CONNECTION_TYPES:
		if resolve_connection(type, from_count, to_count) != null:
			compatible.append(type)

	if compatible.is_empty():
		if from_count == 1:
			return "1-x"
		if to_count == 1:
			return "x-1"
		return "33straight"

	return _pick_random(compatible)


static func make_node_instance_id(depth: int, node_index: int, node = null) -> String:
	var node_id := "empty"
	if typeof(node) == TYPE_DICTIONARY:
		var value = node.get("id")
		if value != null:
			node_id = str(value)
	return "%s-%s-%s" % [depth, node_index, node_id]


static func generate_random_map_state() -> Dictionary:
	randomize()
	if not _ensure_loaded():
		return {}

	var breaks: Array = []
	var depth := 1
	var start_node := _find_node("start", 0)
	var new_card_node := _find_node("newcard", 1)
	var battle_node := _find_node("battle", 5)

	breaks.append({
		"depth": depth,
		"num_of_nodes": 1,
		"connection_type": [],
		"is_battle": false,
		"nodes": [start_node],
	})
	depth += 1

	for battle_number in range(1, 6):
		for break_number in range(2):
			var is_first_playable_break := battle_number == 1 and break_number == 0
			var break_category := "card-collection" if break_number == 0 else "misc-upgrade"
			var num_of_nodes := 1 if is_first_playable_break else _random_int(2, 3)
			var nodes: Array = [new_card_node] if is_first_playable_break else _get_random_break_nodes(num_of_nodes, break_category)
			breaks.append({
				"depth": depth,
				"num_of_nodes": num_of_nodes,
				"connection_type": [],
				"is_battle": false,
				"nodes": nodes,
			})
			depth += 1

		breaks.append({
			"depth": depth,
			"num_of_nodes": 1,
			"connection_type": [],
			"is_battle": true,
			"nodes": [battle_node],
		})
		depth += 1

	for index in range(breaks.size() - 1):
		var current_break: Dictionary = breaks[index]
		var next_break: Dictionary = breaks[index + 1]
		current_break["connection_type"] = [
			_get_random_connection_type(
				current_break["num_of_nodes"],
				next_break["num_of_nodes"]
			)
		]

	var first_break: Dictionary = breaks[0]
	var first_node: Dictionary = first_break["nodes"][0]
	var first_node_instance_id := make_node_instance_id(first_break["depth"], 0, first_node)

	return {
		"current_depth": first_break["depth"],
		"selected_node_id": first_node_instance_id,
		"player_position": {
			"depth": first_break["depth"],
			"node_index": 0,
			"node_instance_id": first_node_instance_id,
		},
		"breaks": breaks,
	}
