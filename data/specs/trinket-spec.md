# Trinket Reward Rules

This document describes the trinket reward screen in `app/(tabs)/trinket.tsx`, checked against the trinket catalog in `app/trinkets.ts`, the Packrat card in `app/cards.ts`, and run inventory state in `app/game-state.tsx`.

## Purpose

The reward room fills the first empty trinket slot each time the player chooses a reward. A normal room shows three randomly selected trinket choices. The player can keep choosing until the inventory has no empty slots, at which point the room saves the updated inventory and returns to the map.

If the inventory is already full when the room opens, the normal choices are replaced by a Packrat reveal. Tapping Packrat plays its exit animation and returns to the map. In the current code, this branch does **not** add Packrat to the deck or change the trinket inventory.

## Constants and formulas

| Name | Value or formula | Meaning |
|---|---|---|
| `CHOICES_PER_ROUND` | `3` | Number of trinket choices shown in a normal reward step. |
| `RETURN_DELAY_MS` | `1500` milliseconds | Delay before returning to the map after a normal room completes. |
| `PACKRAT_ROUTE_DELAY_MS` | `1500` milliseconds | Delay before returning after selecting the Packrat reveal. |
| Packrat animation | Translate Y to `500` over `250` ms | Moves the Packrat card downward before navigation. |
| Next empty slot | Index of the first `null` slot, or `-1` if none | Reward choices are placed into this slot. |
| Offer count | `min(3, number of unique trinket names)` | The shuffled trinket pool is de-duplicated by name and then sliced to three. |

The trinket choice shuffle uses Fisher–Yates on a copied list: for each index from the end down to 1, choose a random index from 0 through the current index and swap. Randomness uses `Math.random()` and is not seeded.

## Trinket catalog

The current catalog has six trinkets, so normal offers contain three distinct names chosen at random:

| Trinket | Effect when used in battle |
|---|---|
| Bottle Squirrel | Adds a Squirrel to the battle hand. |
| Pliers | Adds 1 to the battle score. |
| Scissors | Lets the player remove an occupied opponent-side card. |
| Hoggy Bank | Adds 4 bones. |
| Hourglass | Skips the opponent attack phase for one round. |
| Fan | Gives player attacks Flying for one round. |

These are battle effects, not effects triggered by taking the trinket reward. The reward room simply stores the selected trinket in the inventory.

## Normal reward flow

1. On focus, copy the run's trinket slots into temporary working slots and generate a fresh set of up to three choices.
2. The first empty slot is highlighted as the target.
3. Choosing a trinket copies it into that first empty slot.
4. If another slot is still empty, generate a new random set of choices. The player can then fill the next first-empty slot.
5. When no empty slot remains, save the completed working inventory to the run and start a 1.5-second return timer.
6. When the timer expires, replace the reward screen with the map.

The run's standard inventory has three positions. Each empty position is filled in array order, so later choices go into later empty slots. The player can receive multiple trinkets in one visit if multiple slots are empty.

## Full-inventory flow

If no empty slot exists when the room is initialized:

1. Set the full-slots reveal state.
2. Show the message “Your pockets were full, but a critter revealed himself.” and the Packrat card, if that card exists in `miscCards`.
3. Tapping Packrat once marks it selected, moves it down 500 units over 250 ms, and schedules map navigation after 1.5 seconds.
4. The trinket inventory and deck are unchanged by this selection.

If Packrat is missing from `miscCards`, the full-slots screen still shows its message but has no selectable card or route action.

## State variables and values

### Screen-owned state

| Variable | Type / initial value | Purpose and updates |
|---|---|---|
| `workingSlots` | `(Trinket \| null)[]`, initialized as a clone of run trinkets | Temporary inventory while choosing rewards. Replaced from the latest run inventory on each focus reset. |
| `choiceSet` | `Trinket[]`, initially `pickChoices()` | Current set of distinct-name choices. Replaced after each successful pick when an empty slot remains, and refreshed on focus. |
| `isResolving` | boolean, initially `false` | Blocks further reward choices once the normal room is complete and saved. |
| `isFullSlotsReveal` | boolean, initially `false` | Selects the Packrat reveal screen when the inventory is full at room initialization. |
| `hasSelectedPackrat` | boolean, initially `false` | Ensures the Packrat card can be selected only once per screen visit. |

### Refs and derived values

| Variable | Purpose |
|---|---|
| `routeTimeoutRef` | Holds the scheduled map-navigation timer; cleared on focus reset and when the focus effect cleans up. |
| `gameRunTrinketsRef` | Keeps the latest run inventory available to `resetRoom` without depending on a particular render. Updated whenever `gameRun.trinkets` changes. |
| `packratTranslateY` | Animated vertical offset for the Packrat card, initialized to 0 and reset on room reset. |
| `packratCard` | The `Packrat` entry from `miscCards`, or `null` when none exists. |
| `nextEmptySlotIndex` | First `null` position in `workingSlots`, or `-1` when full. |
| `startingSlots` | Local variable in `resetRoom`: cloned latest run inventory. |
| `startingEmptySlotIndex` | Local variable in `resetRoom`: first empty index of `startingSlots`. |
| `shouldShowFullSlotsReveal` | Local boolean set when no empty slot exists at room reset. |
| `nextSlots` | Local cloned inventory used to place a picked trinket before updating state. |
| `nextMissingSlot` | Local result after a pick; determines whether to refresh choices. |

### Run state

- `gameRun.trinkets` is the persistent inventory.
- `setTrinkets` stores a cloned completed working inventory when all slots have been filled.
- `gameRun.deck` is not modified by the full-inventory Packrat branch.
- No map, deck, totem, score, bones, or battle state is changed by the trinket reward screen.

## Room reset and turn/order details

Whenever the reward screen gains focus, `resetRoom`:

1. Clones the latest trinket inventory from `gameRunTrinketsRef`.
2. Finds its first empty slot.
3. Sets `isFullSlotsReveal` if there is no empty slot.
4. Generates a fresh choice set.
5. Clears `isResolving` and `hasSelectedPackrat`.
6. Resets the Packrat animation to position 0.
7. Cancels any still-pending route timeout.

After reset, an effect watches the working slots. If there is no empty slot, the full-slots reveal is not active, and the room is not already resolving, it calls `finishRoom`. That function saves a cloned inventory, sets resolving, and starts the 1.5-second return timer.

## Edge cases and implementation details

- Choices are unique by trinket `name`, not by object identity. The catalog is copied and shuffled, then the first instance of each name is retained.
- If the catalog has fewer than three unique names, fewer than three choices are shown. The current catalog has six.
- There is no persistent trinket stock or duplicate restriction. A trinket already in the inventory can be offered again and chosen into another empty slot.
- A chosen trinket fills the first empty slot only. There is no slot-picking UI.
- Choosing a trinket when the inventory is already full, or while resolving, has no effect.
- The final pick updates local working state; the effect observing that state saves the full inventory and begins navigation. It does not require another user action.
- If the inventory is already full on entry, the room does not immediately call `finishRoom`; it shows the Packrat branch instead.
- The full-inventory reveal does not grant the Packrat card in the current implementation. The card is only rendered and animated. No deck append helper is called.
- `finishRoom` saves inventory before the map route occurs. If the route timer is canceled by losing focus, the saved trinkets remain; focus reset then reloads that saved inventory.
- The normal return timeout and Packrat timeout share the same ref. In ordinary flow, only one branch is active. If external navigation causes a reset before a timer fires, reset clears it.
- The timeout is cleared on focus cleanup and on a subsequent reset. The component has no separate unmount-only cleanup effect for this timer; cleanup is supplied by the focus effect.
- The full-slots message can render without Packrat if that catalog entry is unavailable, but then there is no press target.
- The `returningText` style is defined but not rendered.

## Source review

The rules above were checked against `app/(tabs)/trinket.tsx`, `app/trinkets.ts`, `app/cards.ts`, and `app/game-state.tsx`. The linked totem spec covers the separate totem reward flow: [totem-spec.md](./totem-spec.md). This document reflects three-choice unique-name offers, first-empty-slot placement, persistence when full, and the actual Packrat branch behavior.
