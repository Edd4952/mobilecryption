# Map Generation Rules

This document describes `scripts/map/map_generation.gd` in plain language. The script generates map data; it does not render the map or handle player movement. Its behavior has been reviewed against `app/map-generation.ts` and the current `data/nodetypes.json`.

## Purpose and output

`MapGeneration.generate_random_map_state()` builds and returns a `Dictionary` describing one complete map. The map contains:

- A start node.
- Five stages, each with two event rows and one battle row.
- Random connections between each adjacent pair of rows.
- An initial player position at the start node.

The returned dictionary uses GDScript-style snake_case keys:

- `current_depth`
- `selected_node_id`
- `player_position`
- `breaks`

Each row dictionary contains `depth`, `num_of_nodes`, `connection_type`, `is_battle`, and `nodes`. Each node is the dictionary loaded from `data/nodetypes.json`.

If the node-type data cannot be loaded or validated, generation reports an error and returns an empty dictionary rather than a partially initialized map.

## Constants

| Constant | Value | Purpose |
|---|---|---|
| `NODE_TYPES_PATH` | `"res://data/nodetypes.json"` | Resource path for node definitions. |
| `CARD_COLLECTION_IDS` | `newcard`, `newcardCost`, `newcardClass` | Node IDs placed in card-collection rows. |
| `MISC_UPGRADE_IDS` | `campfire`, `sacrifice`, `trinket`, `totem` | Node IDs placed in miscellaneous-upgrade rows. |
| `CONNECTION_TYPES` | 12 names, listed below | Candidate connection patterns considered for each adjacent row pair. |

The current JSON node catalog has nine entries: `start`, `newcard`, `newcardCost`, `newcardClass`, `campfire`, `trinket`, `sacrifice`, `totem`, and `battle`. It includes display metadata such as icons, but map generation uses node IDs for categorization and copies the full node dictionaries into the map.

## Static state variables

These values are shared by all calls to the static functions:

| Variable | Initial value | Meaning |
|---|---|---|
| `_node_list` | `[]` | Full node-definition array loaded from JSON. |
| `_node_by_id` | `{}` | Lookup dictionary from each node ID to its node dictionary. |
| `_break_node_pools` | `{}` | Lookup of the two event categories to arrays of eligible nodes. Once loaded, these pools are reused by later map generation calls. |

Once `_node_list` is nonempty, `_ensure_loaded()` returns success without rereading the file or rebuilding the lookup tables. The loaded node data is therefore a process-lifetime cache.

There are no per-map persistent state variables in this script. Generation uses local variables and returns a new map dictionary.

## Map construction order

When `generate_random_map_state()` runs:

1. It calls `randomize()` to seed Godot's global random number generator.
2. It calls `_ensure_loaded()`. If loading or validation fails, it returns `{}` immediately.
3. It looks up the start, first card node, and battle node.
4. It creates a start row at depth 1, with one node and no outgoing connection yet.
5. It creates five stages. Each stage adds:
   - A card-collection row.
   - A miscellaneous-upgrade row.
   - A one-node battle row.
6. It assigns a connection type to each row except the last, based on that row's node count and the next row's count.
7. It builds the initial player position and returns the map dictionary.

The map always has `1 + (5 × 3) = 16` rows, provided node data loads successfully. Depths run consecutively from 1 through 16. There are 15 adjacent-row connections. The final battle row has an empty `connection_type` array.

### Event row sizes and contents

- The first card-collection row is special: it always has one `newcard` node.
- Every other card-collection row has a random integer count of 2 or 3 and uses that many distinct nodes from the card-collection pool.
- Every miscellaneous-upgrade row has a random integer count of 2 or 3 and uses that many distinct nodes from the miscellaneous-upgrade pool.
- Each battle row has exactly one `battle` node and `is_battle: true`.
- The start and event rows have `is_battle: false`.

The category pool is shuffled before taking the requested number of nodes, so the same category node cannot occur twice in a single row. The same node type may appear in different rows.

## Randomness and formulas

| Helper | Rule |
|---|---|
| `_random_int(min_value, max_value)` | Returns an integer from `min_value` through `max_value`, inclusive, using `randi_range`. |
| `_pick_random(items)` | Returns a uniformly selected array element; returns `null` for an empty array. |
| `_shuffle(items)` | Duplicates the input array, then performs Fisher–Yates swaps from the final index down to 1. The original array is not reordered. |
| `_get_random_break_nodes(count, category)` | Shuffles the selected category pool and returns elements from index 0 up to `count - 1`. |
| `_get_random_connection_type(from_count, to_count)` | Finds all compatible connection types and randomly picks one. Uses fallback rules if none resolve. |

The Fisher–Yates step for index `i` chooses `swap_index` uniformly from `0..i` and swaps those entries. This yields a randomized ordering without replacement.

The `randomize()` call occurs every time a new map is generated. Because the script uses Godot's shared random-number generator, this also reseeds the generator used elsewhere in the project.

## Connection resolver rules

`resolve_connection(type, from_count, to_count)` returns one array per source node. Each inner array lists the indices of reachable nodes in the next row. Indices start at zero. If the type is unknown or its required row counts do not match, it returns `null`.

| Type | Required counts | Source-to-destination connections |
|---|---:|---|
| `1-x` | 1 → any count ≥ 1 | Source 0 connects to every destination: `[0, 1, …, to_count - 1]`. |
| `x-1` | Any source count → 1 | Every source connects to destination 0. |
| `22straight` | 2 → 2 | Source 0→0; source 1→1. |
| `22divergeleft` | 2 → 2 | Source 0→0,1; source 1→1. |
| `22divergeright` | 2 → 2 | Source 0→0; source 1→0,1. |
| `32convergeleft` | 3 → 2 | Source 0→0; source 1→0; source 2→1. |
| `32convergeright` | 3 → 2 | Source 0→0; source 1→1; source 2→1. |
| `23divergeleft` | 2 → 3 | Source 0→0,1; source 1→2. |
| `23divergeright` | 2 → 3 | Source 0→0; source 1→1,2. |
| `33straight` | 3 → 3 | Source 0→0; source 1→1; source 2→2. |
| `33divergeleft` | 3 → 3 | Source 0→0; source 1→0,1; source 2→1,2. |
| `33divergeright` | 3 → 3 | Source 0→0,1; source 1→1,2; source 2→2. |

For example, `[[0, 1], [1]]` means source node 0 can reach next-row nodes 0 and 1, while source node 1 can reach next-row node 1.

### Picking a connection type

The resolver checks each name in `CONNECTION_TYPES` and treats a type as compatible when `resolve_connection()` returns a non-null matrix. It randomly selects from the compatible set.

If no types are compatible, fallback selection is:

1. If `from_count == 1`, use `1-x`.
2. Else if `to_count == 1`, use `x-1`.
3. Otherwise, use `33straight`.

The fallback is intended for unsupported row-size combinations. It does not guarantee a valid matrix for arbitrary invalid counts. For maps generated by this script, adjacent row sizes are 1, 2, or 3 and one of the listed patterns is compatible.

## Node loading and validation

`_ensure_loaded()` behaves as follows:

1. If `_node_list` is already nonempty, report success and use the cached data.
2. If the JSON file is missing, report an error and return false.
3. Parse the JSON. It must be a nonempty array.
4. Every array entry must be a dictionary with a nonempty string `id`.
5. Save the parsed array, build `_node_by_id`, and build both event pools from the ID constants.
6. Require at least three nodes in each event pool. If either pool is too small, report an error, clear all three caches, and return false.
7. Otherwise return true.

Three nodes are required in each pool because event rows can request up to three nodes, and `_get_random_break_nodes` selects without replacement.

This validation does not require that `start`, `newcard`, or `battle` specifically exist, does not validate icon fields, and does not reject duplicate IDs. Those conditions affect lookup behavior as described below.

## Node lookup and instance IDs

`_find_node(node_id, fallback_index)`:

- Returns the dictionary mapped to `node_id` when present.
- Otherwise returns the node at `fallback_index` if that index exists.
- Otherwise returns an empty dictionary.

The generator uses these lookups:

| Requested node | Fallback index |
|---|---:|
| `start` | 0 |
| `newcard` | 1 |
| `battle` | 5 |

With the current nine-node JSON, all requested IDs exist, so fallback indices are not used.

`make_node_instance_id(depth, node_index, node)` formats an ID as:

`depth-nodeIndex-nodeId`

If `node` is not a dictionary, or its `id` value is null, the final segment is `"empty"`. Otherwise the ID value is converted to a string. This helper does not escape hyphens or other characters in a node ID.

## Returned map state

On successful generation, the returned dictionary has this shape:

| Key | Value |
|---|---|
| `current_depth` | Depth of the first row, normally 1. |
| `selected_node_id` | Instance ID of the first node in the start row. |
| `player_position.depth` | Depth of the start row. |
| `player_position.node_index` | `0`, the first node in that row. |
| `player_position.node_instance_id` | Same start-node instance ID as `selected_node_id`. |
| `breaks` | Array of 16 row dictionaries in increasing depth order. |

Each row includes:

| Key | Meaning |
|---|---|
| `depth` | One-based row depth. |
| `num_of_nodes` | Declared node count for that row. |
| `connection_type` | Empty for the final row; otherwise a one-item array containing the chosen type to the next row. |
| `is_battle` | True only for the five battle rows. |
| `nodes` | Node dictionaries for the row. |

## Function-by-function reference

| Function | Responsibility |
|---|---|
| `_ensure_loaded()` | Loads, validates, indexes, and categorizes node JSON; caches successful data. |
| `_indices(count)` | Builds integer indices from zero up to but not including `count`. |
| `resolve_connection(type, from_count, to_count)` | Resolves one named connection pattern or returns `null` when invalid/unknown. |
| `_random_int(min_value, max_value)` | Inclusive random integer helper. |
| `_pick_random(items)` | Random array element or `null` for empty input. |
| `_shuffle(items)` | Randomized copy using Fisher–Yates. |
| `_find_node(node_id, fallback_index)` | Node dictionary lookup with positional fallback. |
| `_get_random_break_nodes(count, category)` | Random distinct node dictionaries from a category pool. |
| `_get_random_connection_type(from_count, to_count)` | Random compatible connection pattern with fallback. |
| `make_node_instance_id(depth, node_index, node)` | Stable string ID for one node occurrence. |
| `generate_random_map_state()` | Seeds randomness, ensures data, builds rows and connections, initializes the player, and returns the map. |

## Edge cases

- A missing file, invalid JSON shape, missing/empty string node ID, or event pool smaller than three causes an error and returns `{}` from map generation.
- The error return is empty rather than a `MapState`-shaped dictionary. Callers must handle that failure result.
- The loader checks pool sizes, not the presence of required `start`, `newcard`, or `battle` IDs. A missing required node may be replaced by a positional fallback or, if no fallback is available, an empty dictionary.
- Current fallback index 5 is the sixth JSON node (`trinket` in the current list), not the `battle` node. If `battle` is absent and the JSON ordering remains unchanged, the fallback creates a row whose node is `trinket` but whose `is_battle` flag is true.
- Duplicate IDs overwrite earlier entries in `_node_by_id`, though duplicate entries remain in `_node_list` and can appear in event pools if they match category IDs.
- An unknown category in `_get_random_break_nodes` uses an empty pool and returns no nodes. The generated map only requests the two defined category names.
- `_pick_random([])` returns null. The normal map generation path has compatible connection types and validated nonempty event pools, so this is not expected for generated maps.
- The fallback connection type can be incompatible with the provided counts for unusual or invalid inputs; generated row counts avoid those combinations.
- Random output is not deterministic. Repeated calls create different maps, and each call invokes `randomize()` on the shared Godot RNG.
- Node instance IDs use the node ID verbatim. IDs containing hyphens can make the formatted string ambiguous to parsers that split on hyphens.
- The GDScript output keys are snake_case (`num_of_nodes`, `connection_type`, etc.). The TypeScript map type uses camelCase (`numOfNodes`, `connectiontype`, etc.); consumers must use the key convention for the runtime they are in.

## Review against TypeScript

The GDScript preserves the TypeScript behavior for the current data in these areas:

- Node category membership and event pools.
- All 12 connection resolver matrices and compatibility checks.
- Inclusive 2–3 event-row random counts.
- Fisher–Yates node and connection selection.
- The 16-row map structure, depths, battle positions, and initial player location.
- Node lookup and node-instance-ID intent.

The GDScript-specific implementation additionally loads node definitions from JSON, caches them, validates node IDs and category pool sizes, and returns an empty dictionary on load/validation failure. It uses snake_case output keys to follow GDScript conventions. Its randomization uses Godot's global RNG and calls `randomize()` for every generated map rather than JavaScript's `Math.random()`.
