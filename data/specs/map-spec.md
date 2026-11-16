# Map Rules

This document describes how the map is generated, navigated, and advanced in `app/(tabs)/map.tsx`, including the map generator in `app/map-generation.ts` and the run progression in `app/game-state.tsx`.

## Purpose and movement

The map is a series of rows, called breaks. Each row contains one or more event nodes. Lines connect nodes in one row to nodes in the next row. The player begins at the start node and moves forward one row at a time by selecting a connected node.

The current node is the player's position. Only that node and reachable nodes in the immediately following row can be selected. Selecting the current node does nothing. Choosing a reachable node updates the selected location, then routes to the screen for that node. When the player returns to the map, the map position is synchronized to the selected node.

Rows are stored in increasing depth order, but drawn in reverse order so the start is visually lower and later rows appear higher.

## Map construction

A newly generated map contains **16 rows**:

1. One start row.
2. Five stages, each containing two event rows and then one battle row.

Each map therefore has five battles and ten non-battle event rows, in addition to the start row.

The start row is at depth 1 and contains one `start` node. The first event row is at depth 2 and is guaranteed to contain one `newcard` node. Every other event row contains either two or three nodes, chosen randomly with equal integer outcomes.

Event rows alternate categories:

- First row of each stage: **card collection**. Nodes are randomly selected from `newcard`, `newcardCost`, and `newcardClass`.
- Second row of each stage: **miscellaneous upgrade**. Nodes are randomly selected from `campfire`, `sacrifice`, `trinket`, and `totem`.

Each category's node list is shuffled and the first two or three nodes are used. A node is not repeated within its own row, but the same node type may occur in other rows. Every stage ends with a single `battle` node.

The generator assigns a connection type to every pair of adjacent rows. It chooses randomly among types compatible with the two row sizes. Connection types and their exact lane relationships are listed below.

## Constants and formulas

| Name | Value or formula | Meaning |
|---|---|---|
| `PLAYER_ICON_SIZE` | `48` | Width and height used to position the player marker over the current map node. |
| `ROUTE_AFTER_MOVE_DELAY_MS` | `400` milliseconds | Delay before navigating after selecting most event or battle nodes. |
| Theme 1 color | `#af721d` | Standard map node and connection color. |
| Theme 2 color | `#1daf57` | Standard map node and connection color. |
| Theme 3 color | `#5fbbd5` | Standard map node and connection color. |
| Event-row size | Random integer 2–3, inclusive | Number of nodes in non-first event rows. |
| Map row count | `1 + 5 × 3 = 16` | One start row plus five groups of two events and one battle. |
| Node instance ID | `depth-nodeIndex-nodeId` | Identifies one particular node occurrence on a map. |
| Player marker X | `rowX + nodeX + nodeWidth / 2 - 48 / 2` | Centers the 48-unit marker on its node. |
| Player marker Y | `rowY + nodeY + nodeHeight / 2 - 48 / 2` | Centers the 48-unit marker on its node. |
| Desired scroll Y | Clamp(`playerCenterY - viewportHeight / 2`, `0`, `contentHeight - viewportHeight`) | Scrolls the current position toward the vertical center when possible. |
| Marker movement | 320 ms, quadratic ease-in-out | Animation used when the player moves to another node. |
| Theme progression | `1 → 2 → 3 → 1` | Theme number advances after completing a map. |
| Difficulty progression | `min(5, currentDifficulty + 1)` | Difficulty increases by one per completed map, up to 5. |

`randomInt(min, max)` is inclusive at both ends and is implemented as `floor(random × (max - min + 1)) + min`. Shuffling uses a Fisher–Yates pass, choosing a random remaining index at each step.

## Connection rules

Each connection matrix lists the destination indices reachable from each source index. Indices are zero-based within their row.

| Type | Source count → destination count | Connections by source index |
|---|---:|---|
| `1-x` | 1 → any positive count | The sole source connects to every destination. |
| `x-1` | Any positive count → 1 | Every source connects to destination 0. |
| `22straight` | 2 → 2 | 0→0; 1→1. |
| `22divergeleft` | 2 → 2 | 0→0,1; 1→1. |
| `22divergeright` | 2 → 2 | 0→0; 1→0,1. |
| `32convergeleft` | 3 → 2 | 0→0; 1→0; 2→1. |
| `32convergeright` | 3 → 2 | 0→0; 1→1; 2→1. |
| `23divergeleft` | 2 → 3 | 0→0,1; 1→2. |
| `23divergeright` | 2 → 3 | 0→0; 1→1,2. |
| `33straight` | 3 → 3 | 0→0; 1→1; 2→2. |
| `33divergeleft` | 3 → 3 | 0→0; 1→0,1; 2→1,2. |
| `33divergeright` | 3 → 3 | 0→0,1; 1→1,2; 2→2. |

The generator lists all connection types, filters them to those whose resolver accepts the current row counts, and randomly picks one. If none are compatible, it falls back to `1-x` when the source count is 1, `x-1` when the destination count is 1, or `33straight` otherwise.

When the map screen resolves a matrix, it removes duplicate and out-of-range destination indices. If a type has no resolver or produces no matrix, it uses a full matrix in which every source connects to every destination. If there are no source rows, the result is empty; if there are no destinations, every source has no targets. Only destinations that actually contain a node are considered reachable.

## Selecting nodes and destinations

Pressing a reachable node:

1. Sets `currentDepth` and `selectedNodeId` to that node.
2. Moves the player marker to that node.
3. Routes according to the node:

| Node | Destination | Navigation timing |
|---|---|---|
| `battle` or any row marked `isBattle` | Battle screen | After 400 ms |
| `campfire` | Campfire screen | After 400 ms |
| `trinket` or `gift` | Trinket screen | After 400 ms |
| `newcard` | New-card screen | Immediately |
| `newcardCost` | New-card-by-cost screen | Immediately |
| `newcardClass` | New-card-by-class screen | After 400 ms |
| `sacrifice` | Sacrifice screen | After 400 ms |
| `totem` | Totem screen | After 400 ms |
| `start` or an unrecognized node | No route is issued | No action beyond the map state update, if selected as a reachable node |

Rows marked as battles route to the battle screen regardless of the node ID. The current node is shown as selectable but cannot trigger movement or a route.

The map opens an event screen using a push-style route, so the event can return to the map. The player position is finalized from `selectedNodeId` when the map is focused. The map's second focus check restores `selectedNodeId` to the current player node if those values differ.

## Completing a map and run progression

When the map screen gains focus, it checks whether the player's current position is:

- In the final row,
- In a row marked as a battle, and
- On a node whose ID is `battle`.

If all are true, and this map number has not already been completed in the current screen instance, the run advances automatically. Advancing generates a new random map, increments the map number, cycles the theme, increases difficulty up to 5, and sets `canContinue` to true.

The completion guard remembers the last completed map number in a screen ref to avoid advancing the same map repeatedly during focus changes. A newly mounted map screen starts with that guard unset.

## Map screen controls

- **Deck:** Swipe upward on the map (vertical movement must exceed 12 and be greater than horizontal movement) and release after moving upward by more than 60 to open the deck modal. The modal shows the run deck; tapping its backdrop or using the system close action closes it.
- **Pause menu:** The menu button opens the pause modal. Resume or tapping the backdrop closes it. Main Menu closes it and pushes the main menu route.
- **Map scrolling:** The map scroll view itself is not manually scrollable. When layout measurements are available, it automatically scrolls to keep the player marker near the viewport center, clamped to the scrollable content bounds.
- **Player marker:** Initially placed instantly at the current node; subsequent position changes animate it over 320 ms. Marker and scroll updates wait until node and row layouts have been measured.

## Every map-screen state value

### Persistent run map state

The map is part of `gameRun` and is persisted with the run. Its fields are:

| Field | Meaning |
|---|---|
| `currentDepth` | Depth of the current map row. Updated when choosing a node and initialized from the inferred player position if missing. |
| `selectedNodeId` | Instance ID of the selected/current node. This includes depth, row index, and node ID. |
| `playerPosition.depth` | Current row depth. |
| `playerPosition.nodeIndex` | Zero-based index of the current node within its row. |
| `playerPosition.nodeInstanceId` | Instance ID for the current node; optional in the type, but generated maps provide it. |
| `breaks` | The ordered map rows. Each break has a `depth`, `numOfNodes`, `connectiontype`, `isBattle`, and `nodes`. |
| Each node's `id` | Node event type such as `campfire`, `battle`, or `newcard`. |
| Each node's `icon` and `iconLibrary` | Display metadata; these do not change map rules. |
| `connectiontype` | A one-element array containing the connection type to the next row; the final row has no outgoing connection. |
| `isBattle` | Marks battle rows and controls their appearance and route destination. |

### Other persistent run values shown or changed by the map

| Value | Meaning |
|---|---|
| `deck` | Current cards, shown in the deck modal. |
| `mapNumber` | Displayed map number; increments on completion. |
| `mapThemeNumber` | Selects the map color theme; cycles 1, 2, 3. |
| `levelDifficulty` | Displayed difficulty; increases on completion to a maximum of 5. |
| `canContinue` | Set to `true` when a map is advanced. Other run logic controls its use. |

### Local React state and refs

| Variable | Purpose |
|---|---|
| `lastCompletedMapNumberRef` | Prevents duplicate completion/advance for the same map number during the screen instance. |
| `deckModalVisible` | Shows or hides the deck modal. |
| `pauseMenuVisible` | Shows or hides the pause menu. |
| `swipeToDeckResponder` | Pan responder that recognizes the upward swipe gesture for opening the deck. |
| `rowLayouts` | Measured screen positions and sizes for each row, keyed by depth. Used for marker placement and connection lines. |
| `nodeLayouts` | Measured positions and sizes for nodes, keyed by node instance ID. |
| `playerXY` | Animated X/Y coordinates for the player marker. |
| `playerPlaced` | Ref indicating whether the marker has been initially positioned; controls instant placement versus animation. |
| `mapScrollRef` | Scroll view reference used for automatic scrolling. |
| `playerVisible` | Controls whether the player marker is rendered. |
| `mapViewportHeight` | Measured visible scroll-view height. |
| `mapContentHeight` | Measured total map content height. |
| `mapCanvasLayout` | Measured map canvas width and height; used to size the SVG connection layer. |

### Derived values

| Value | Meaning |
|---|---|
| `orderedBreaks` | Map rows sorted by ascending depth. |
| `firstOccupiedBreak` | First sorted row containing at least one node. |
| `initialNode` | First node in the first occupied row. |
| `initialNodeInstanceId` | Instance ID for that first node, if present. |
| `selectedNodeId` | Stored selected ID, or the initial node ID when no selection is stored. |
| `activeThemeColor` | Color selected from the three theme colors using `mapThemeNumber`. |
| `playerPosition` | Stored position, or a fallback position at node index 0 of the first occupied row (or first row, or depth 0 if there are no rows). |
| `depthToIndex` | Lookup from row depth to its index in sorted rows. |
| `connectionMatrices` | Resolved source-to-destination index lists for every pair of adjacent rows. |
| `nextBreakDepth` | Depth of the row immediately after the player's current row, if any. |
| `allowedNextIndices` | Existing node indices in that next row connected from the player's current node. |
| `allConnections` | Concrete edges between node instance IDs used to draw lines. |
| `connectionLines` | SVG lines for edges whose source and destination layout measurements are available. |
| `computeTarget(nodeInstanceId)` | Converts a node's measured layout into the marker's top-left canvas coordinates; returns no target until required layout measurements exist. |
| `isPlayerNode` | True for the node at the player's current depth and index. |
| `isNextReachable` | True for a node in the next row whose index is reachable. |
| `canSelect` | True only when the node exists and is either the player's current node or a reachable next node. |

### Exported generated sample

`sampleMapState` is a module-level sample generated when the map module loads. The map screen does not use it; active map gameplay reads `gameRun.map`.

## Edge cases and implementation details

- The initial game run starts with a generated map whose player position is the depth-1 start node.
- If a map has no stored `playerPosition`, the screen derives a fallback position and writes it into map state with the inferred depth and node ID.
- If a stored `selectedNodeId` differs from the stored player position, the map focus logic parses the ID format and synchronizes the player depth/index. IDs that do not match `digits-digits-...` are not used for that synchronization.
- The map's position is based on depth and node index. The node instance ID is used for selection and layout identity.
- Connection targets outside the next row's index range are ignored. Empty node positions are not considered reachable or drawn as edges.
- When a connection type is missing, unknown, or incompatible with the row sizes, the screen connects each source to every destination. The generator normally chooses a compatible type; this fallback protects rendering/navigation of malformed or older map data.
- If there is no next row or the current depth is unknown, there are no reachable next nodes.
- A generated first event row always has one node (`newcard`), while later event rows have two or three. A category's nodes are shuffled before taking the requested number, so a single row cannot contain duplicates from its pool.
- Battle completion is recognized only when the current position is on a final-row `battle` node in a row marked `isBattle`. Being on another node in the final row does not advance the map.
- The map's completion check runs on focus. The map number guard prevents repeated advancement for the same completed map, but it is in-memory screen state rather than persisted run data.
- The timeout used to route from a selected node is not stored in a ref or canceled by this screen. Leaving the map before the 400 ms timeout expires does not cancel the scheduled navigation.
- The deck swipe requires an upward gesture; ordinary map scrolling is disabled.
- Layout-dependent connections and marker placement may not appear until React Native reports row and node layouts.

## Source review

The rules above were checked against `app/(tabs)/map.tsx`, `app/map-generation.ts`, and `app/game-state.tsx`. The spec reflects the generated 16-row, five-battle map, randomized node counts and connections, reachable-node restriction, node routes, completion trigger, and map/theme/difficulty progression.
