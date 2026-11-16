# Campfire Rules

This document describes the campfire screen as implemented in `app/(tabs)/campfire.tsx`, including its interaction flow, random upgrade, values, and edge cases.

## Purpose

At a campfire, choose one card from the current run deck and apply one permanent upgrade to it:

- **Power +1:** add 1 to the card's damage.
- **Health +2:** add 2 to the card's health.

The campfire offers exactly one of these upgrades at a time. The choice is random and cannot be changed by the player through the screen's controls. The upgraded card replaces the original card at the same position in the run deck. After the upgrade, the game returns to the map.

## Constants and formulas

| Name | Value or formula | Meaning |
|---|---|---|
| `ROUTE_DELAY_MS` | `1000` milliseconds | Time between applying an upgrade and replacing the screen with the map. |
| `campfireBuff` | `"power"` if `Math.random() < 0.5`; otherwise `"health"` | Chooses the single upgrade offered. The value is randomized when the screen mounts and randomized again whenever the screen gains focus. |
| Power upgrade | `newDamage = oldDamage + 1` | Increases damage by exactly 1. |
| Health upgrade | `newHealth = oldHealth + 2` | Increases health by exactly 2. |
| Card width | `max(82, min(110, floor((screenWidth - 64) / 3.2)))` | Width in layout units, clamped to 82–110. |
| Card height | `cardWidth * (100 / 75)` | Height follows a 75:100 card aspect ratio. |

There are no upgrade caps or special cases based on card name, cost, class, damage, health, or sigils. The chosen stat is changed on the selected card as-is. The screen does not add sigils or change the card's other properties.

## Player flow

1. On focus, the screen clears the resolving indicator and previous applied-upgrade banner, then randomly chooses Power +1 or Health +2.
2. The deck is shown as a horizontal row of cards. Tapping a card selects it. Tapping the currently selected card again deselects it; tapping another card changes the selection.
3. Tap the campfire slot to put the selected card there. This only stages the card: the deck is not changed yet. The deck row is hidden while a card is staged.
4. Tap the plus button to apply the displayed upgrade. If there is no staged card and its recorded deck position, the action does nothing.
5. The upgraded card is written back to the run deck at its original position. The screen displays which buff was applied, blocks further campfire interaction, waits one second, clears its temporary card/selection/banner state, and replaces the screen with the map.

The staged card can be removed before confirming by tapping the open backdrop. This resets the staged card and selection without changing the deck, allowing the player to choose again. There is no confirmation prompt.

## State and data

### Campfire-owned state

| Variable | Type / initial value | Purpose and changes |
|---|---|---|
| `campfireCard` | `Card \| null`, initially `null` | Card currently staged in the campfire slot. Set when a selected deck card is placed there; set to the upgraded copy after confirmation; cleared when canceled or after the route delay. |
| `selectedDeckIndex` | `number \| null`, initially `null` | Index of the selected card in the current deck. Tapping the selected card toggles this to `null`; staging a card clears it. |
| `slottedDeckIndex` | `number \| null`, initially `null` | Deck index captured when a card is staged. Used to write the upgraded card back to the same deck position. Cleared by the reset function. |
| `isResolvingCampfire` | `boolean`, initially `false` | Prevents staging, canceling, changing selection, or confirming again while the upgrade is resolving. Set to `true` after a successful upgrade; set to `false` whenever the screen gains focus. |
| `appliedBuff` | `"power" \| "health" \| null`, initially `null` | Controls the confirmation banner. Set after the upgrade and cleared on focus or reset. |
| `campfireBuff` | `"power" \| "health"` | The upgrade currently offered. Randomized at initialization and again on every focus event. |

### References and derived values

| Value | Source | Purpose |
|---|---|---|
| `routeTimeoutRef` | Ref to a timeout handle or `null` | Holds the pending one-second navigation timeout. The timeout is canceled when the screen unmounts. |
| `screenWidth` | `useWindowDimensions()` | Current screen width used for card sizing. |
| `selectedDeckCard` | `gameRun.deck[selectedDeckIndex]`, or `null` if no valid card is at that index | Card represented by the current deck selection. |
| `cardWidth` | Formula above, memoized from `screenWidth` | Display width for deck and staged cards. |
| `cardHeight` | Formula above, memoized from `cardWidth` | Display height for deck and staged cards. |

### Run data used or changed

- `gameRun.deck` supplies the selectable cards.
- `replaceDeckCardAt(index, card)` updates the run deck. It ignores an index outside the deck's current bounds.
- The update copies the staged card's properties and changes only `damage` or `health`, as appropriate.
- The campfire does not itself modify run difficulty, map state, trinkets, or totem data.

## Rules and edge cases

- A card must be selected before it can be staged. Tapping the campfire slot with no valid selection has no effect.
- A staged card cannot be replaced directly with another card. Cancel it using the backdrop, then select and stage a different card.
- Canceling only clears temporary screen state; it does not consume the campfire or alter the deck.
- Confirmation is unavailable until both a staged card and its deck index exist.
- The card is upgraded immediately on confirmation, before the one-second delay and map navigation. Leaving the screen during that interval does not undo the deck update.
- While `isResolvingCampfire` is true, the backdrop, deck-card selection, campfire slot, and plus button do not perform their normal actions.
- The random buff is selected on focus, not when a card is picked. Refocusing the screen before confirming can therefore change which buff is offered. The focus handler does not clear a staged card or its saved deck index.
- The screen's reset operation clears `campfireCard`, `selectedDeckIndex`, `slottedDeckIndex`, and `appliedBuff`; it does not reset `campfireBuff` or `isResolvingCampfire`. A later focus event sets `isResolvingCampfire` to false and rolls a new buff.
- The staged card is stored as a card value while the deck position is stored separately as an index. If another part of the app changes the deck while the card is staged, confirmation still attempts to write the staged card to the saved index. In ordinary campfire flow, the deck is not changed between staging and confirming.
- If the saved index is no longer in range when confirmation runs, `replaceDeckCardAt` leaves the deck unchanged; the campfire screen still enters its resolving state and schedules map navigation.
- The timeout is cleared on unmount. The upgrade itself is not rolled back if that happens after confirmation.
- The screen does not have an explicit skip or decline action. A player can leave using app navigation, but that is not a campfire rule or a guaranteed in-screen route.

## Source review

The rules above were checked against the campfire screen and the run-state deck replacement behavior in `app/game-state.tsx`. In particular, the specification reflects the exact +1 damage / +2 health formulas, random buff selection on focus, same-index deck replacement, one-second navigation delay, and the fact that focus does not clear a staged card.
