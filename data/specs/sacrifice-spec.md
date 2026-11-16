# Sacrifice Rules

This document describes the deck sacrifice screen in `app/(tabs)/sacrifice.tsx`, checked against the card definition in `app/cards.ts` and run deck update logic in `app/game-state.tsx`.

## Purpose

Choose one card to receive sigils and a different card to sacrifice. The sacrifice card is removed from the run deck. Its distinct sigil names that the recipient does not already have are added to the recipient as bonus sigils. The recipient remains in the deck.

This screen transfers sigils only. It does not transfer damage, health, cost, class, or other card properties.

## Constants and formulas

| Name | Value or formula | Meaning |
|---|---|---|
| `ROUTE_DELAY_MS` | `1000` milliseconds | Delay after applying the sacrifice before replacing the screen with the map. |
| Card width | `max(82, min(110, floor((screenWidth - 64) / 3.2)))` | Display width, clamped between 82 and 110 layout units. |
| Card height | `cardWidth × (100 / 75)` | Display height using a 75:100 aspect ratio. |
| Candidate eligibility for sacrifice | `card.sigils.length > 0 OR bonusSigilNames.length > 0` | Only cards with at least one sigil name can be sacrificed. |
| Transferred names | `unique(source sigil names) − recipient sigil names − recipient bonus sigil names` | Names added to the recipient's bonus sigils. |
| Transferred count | `transferredSigilNames.length` | Number displayed in the result banner. |

The recipient’s existing sigils and bonus names are compared by exact name. Transferable names are deduplicated across both the sacrifice card's normal sigils and its bonus sigil names.

## Choosing the recipient and sacrifice

1. Tap the recipient slot. The deck panel opens with all deck cards except the card already chosen as sacrifice.
2. Select a card in the panel. It becomes the recipient and the panel closes.
3. Tap the sacrifice slot. The panel opens with cards that have at least one normal or bonus sigil, excluding the recipient card.
4. Select the card to sacrifice. The panel closes.
5. Once both slots contain different selected deck cards, press the transfer button.

Either selected slot can be cleared by tapping that occupied slot again. The deck panel can be closed without choosing by tapping its transparent backdrop. The recipient and sacrifice can be chosen in either order.

After the transfer button is pressed, the run deck is updated immediately. A banner reports how many sigils were transferred. After one second, temporary selections are cleared and the screen replaces itself with the map.

## Transfer and deck-update rules

When the transfer button is pressed:

1. Collect the recipient's existing normal sigil names and bonus sigil names.
2. Collect the sacrifice card's normal and bonus sigil names.
3. Remove duplicate names from the sacrifice list.
4. Exclude every name already present in either of the recipient's existing name sets.
5. Append the remaining names to the recipient's `bonusSigilNames`.
6. Replace the recipient card in the run deck with this updated card.
7. Remove the sacrifice card from the deck.

Transferred sigils are stored as bonus names, not as full `Sigil` objects. The battle implementation recognizes bonus sigil names as active sigils.

The recipient's own normal sigils, other card fields, and existing bonus names are preserved. The sacrifice card is removed even if it shares all of its sigils with the recipient and the resulting transfer count is zero.

## Every screen state variable

### Screen-owned state

| Variable | Type / initial value | Purpose and updates |
|---|---|---|
| `recipientCard` | `SlottedCard \| null`, initially `null` | Selected recipient card and the deck index where it was selected. Cleared by tapping its slot or by `resetSacrificeState`. |
| `sacrificeCard` | `SlottedCard \| null`, initially `null` | Selected sacrifice card and its original deck index. Cleared by tapping its slot or after a successful transfer. |
| `activeSurface` | `"recipient" \| "sacrifice" \| null`, initially `null` | Which deck panel is open and which selection rule applies. |
| `isResolvingSacrifice` | `boolean`, initially `false` | Blocks slot/panel selection while completion is pending. Set to true after the deck update; set false on focus. |
| `transferredSigilCount` | `number \| null`, initially `null` | Controls the success banner. It is set to the number of names added and cleared by focus/reset. |

`SlottedCard` contains a cloned `Card` and a `deckIndex` captured when chosen.

### Refs and derived layout

| Variable | Purpose |
|---|---|
| `routeTimeoutRef` | Stores the pending one-second map-navigation timer. It is cleared on unmount. |
| `screenWidth` | Current window width used for card sizing. |
| `cardWidth` | Memoized width calculated by the formula above. |
| `cardHeight` | Memoized card height calculated from width. |
| `deckChoices` | Current deck cards available in the open panel, including each card's current array index and excluding the opposite selected card. When the sacrifice panel is open, it also filters to cards with sigils. |
| `canApplySacrifice` | True only when not resolving and both recipient and sacrifice are selected. Controls whether the transfer button is enabled. |

### Run state used or changed

- `gameRun.deck` supplies candidate cards and current deck positions.
- `setDeck` applies the validated deck replacement/removal.
- No other run state is directly changed.

## Edge cases and implementation details

- The same deck index cannot be selected as both recipient and sacrifice: the candidate list excludes the opposite slot's index, and the deck update also checks the indices differ.
- Cards with no `sigils` and no `bonusSigilNames` are excluded only when selecting a sacrifice. Any deck card can be a recipient.
- If every eligible card is already the recipient, the sacrifice panel has no choices.
- If the sacrifice has no new sigil names, the recipient still receives a `bonusSigilNames` array (possibly unchanged or empty), the sacrifice is removed, and the banner says `Transferred 0 sigils`.
- Names already present in either the recipient's normal sigils or bonus names are not added again. Duplicate names on the sacrifice itself are transferred only once.
- Existing duplicate names within the recipient's own normal and bonus fields are not cleaned up; only incoming names are deduplicated against them.
- The card values and sigils are cloned when placed in a slot. The deck update clones each current deck card before changing/removing entries.
- The selected deck indices are captured when cards are chosen. If another part of the app changes deck order or membership before confirmation, indices may point to different cards. The implementation validates only that both indices are still in range and distinct; it does not confirm that the current cards still match the staged selections.
- The deck update writes the recipient to its captured index and then removes the sacrifice with `splice`. If the sacrifice index is lower than the recipient index, removing it shifts the recipient one position earlier in the final deck. The recipient remains present, but may no longer occupy its original index.
- If either captured index is out of range, or both indices are equal, the deck updater returns the current deck unchanged. The UI nevertheless continues its success flow, sets the banner count, enters resolving state, clears the sacrifice slot, and schedules navigation. Thus stale selections can produce a success-shaped UI without changing the deck.
- The UI update occurs regardless of the state updater's validation result; there is no returned success flag.
- After confirmation, the sacrifice slot is cleared, the recipient slot remains visible with its updated card, the deck panel closes, and input is blocked. The deck update and removal occur before the one-second navigation delay.
- Focus sets resolving false, clears the banner, and closes the deck panel, but does not clear `recipientCard` or `sacrificeCard`. The timeout callback calls `resetSacrificeState`, which clears both slots, the active panel, and the banner, but does not set `isResolvingSacrifice` to false. Normally navigation immediately replaces the screen; if it remains or is refocused, the focus handler resets resolving.
- Unmounting clears the timer. It does not undo a deck mutation already made.
- The screen has no explicit skip or cancel-reward button. Selections can be cleared individually before applying; closing a deck panel does not clear either staged card.
- The width clamp keeps cards between 82 and 110 layout units. Height always scales proportionally by 100/75.

## Source review

The rules above were checked against `app/(tabs)/sacrifice.tsx`, `app/cards.ts`, and `app/game-state.tsx`. They reflect the screen's candidate filters, name-based sigil deduplication, transfer into bonus sigil names, recipient update and sacrifice removal, timer behavior, and captured-index edge cases.
