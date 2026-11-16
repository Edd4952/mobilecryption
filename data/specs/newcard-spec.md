# New Card Rules

This document describes the ordinary new-card reward screen in `app/(tabs)/newcard.tsx`, as implemented with the card catalog in `app/cards.ts` and the run deck update in `app/game-state.tsx`.

## Purpose

The screen offers three face-down cards. Reveal cards by tapping them. After revealing, tap one revealed card again to add it permanently to the run deck. The reward is appended to the end of the deck; it does not replace a card or go directly into the battle hand.

There is no cost, limit, or card-type restriction on the reward in this screen. The player may reveal any number of the three cards before selecting one, but only one card can be chosen.

## Constants and formulas

| Name | Value or formula | Meaning |
|---|---|---|
| `CARD_BACK_COUNT` | `3` | Number of choices offered. |
| `CARD_BASE_WIDTH` | `75` | Reference width used for card aspect ratio. |
| `CARD_BASE_HEIGHT` | `100` | Reference height used for card aspect ratio. |
| `CARD_ROUTE_DELAY_MS` | `1500` milliseconds | Delay after choosing a card before replacing the screen with the map. |
| `CARD_FALL_DURATION_MS` | `500` milliseconds | Duration of the chosen card's falling animation. |
| Fisher–Yates shuffle | For `i` from last index down to 1, choose `j = floor(random × (i + 1))` and swap `i` and `j` | Randomizes a copied list in place. |
| Card width | `max(92, floor((screenWidth - 48 - 24) / 3))` | Width of each offered card, with a minimum of 92 layout units and no maximum. |
| Card height | `cardWidth × (100 / 75)` | Preserves the reference card aspect ratio. |
| Falling destination | `translateY = 500` | Moves the chosen card downward by 500 layout units. |

Random values use JavaScript's `Math.random()`. The shuffle operates on a copy, so it does not reorder the source catalog.

## Building the three choices

The `pickThreeCards(sourceDeck)` helper works as follows:

1. Use `sourceDeck` if it has at least one card; otherwise use the full card catalog.
2. Shuffle a copy of that source and clone each card, including a separate copy of its sigils array and sigil objects.
3. If at least three cards are available, use the first three shuffled cards.
4. If fewer than three are available, shuffle and clone the full card catalog, append those cards to the short pool, and take the first three entries.

In this screen, both initialization and focus reset call the helper with the full card catalog. Thus the current run deck does not influence which cards are offered. The offers are randomly selected from the catalog, and a normal catalog with at least three entries produces three distinct catalog entries because it is shuffled and sliced without replacement.

The fallback path does not remove duplicates between the short source pool and the catalog fallback. It matters only if the source pool has fewer than three cards; that is not the source used by this screen.

## Player flow and order

1. The screen creates three random card choices. All start face down.
2. The first tap on a card reveals it. It does not add the card to the deck.
3. The player may reveal other cards in any order.
4. A tap on a card that is already revealed chooses it. The card is appended to the run deck immediately, and that card begins falling.
5. After 1.5 seconds, the screen replaces itself with the map.

After a card has been chosen, further card taps have no effect. There is no explicit cancel or skip button. The map route is a replacement, not a push, so returning behavior is determined by the map navigation stack.

## State and values

### Screen-owned state

| Variable | Type / initial value | Purpose and updates |
|---|---|---|
| `cardChoices` | `Card[]`, initially `pickThreeCards(cards)` | The three card options. Replaced with a newly generated offer whenever the screen gains focus. |
| `revealedIndices` | `number[]`, initially `[]` | Indices of cards whose faces are visible. The first tap on a face-down card adds its index. Reset to empty on focus. |
| `selectedIndex` | `number \| null`, initially `null` | Index of the chosen card. Once set, it blocks every further card press until screen reset. Reset to `null` on focus. |

### Refs and animation state

| Variable | Purpose |
|---|---|
| `routeTimeoutRef` | Holds the pending map-navigation timeout. It is cleared on focus reset and when the focus effect cleans up. |
| `cardTranslateY` | Three persistent `Animated.Value`s, each initially 0, used to animate the corresponding card vertically. Focus reset returns all three values to 0. |

### Derived values

| Variable | Purpose |
|---|---|
| `screenWidth` | Current width from `useWindowDimensions()`. |
| `cardWidth` | Memoized width from the formula above; recalculated when screen width changes. |
| `cardHeight` | Memoized height from the aspect-ratio formula; recalculated when card width changes. |

### Run state

- `appendCardToDeck(card)` adds a shallow copy of the chosen card to the end of `gameRun.deck`.
- It does not remove or replace any existing card.
- The reward persists with the run through the shared game state.
- Other run fields, including the map, trinkets, totem, map number, theme, and difficulty, are not changed by this screen's choice.

The screen does not read the current deck to create its options. The deck is only changed after the second tap on a revealed choice.

## Card and screen presentation

- The title is “Pick a card, any card.”
- All three card backs and choices are displayed side by side.
- Unrevealed choices show the card-back icon; revealed choices use the standard card view.
- Card width is responsive to screen width, but is never less than 92. There is no upper width clamp. On narrow screens the minimum width can exceed the available width.
- The chosen card's animation moves only its content down; the card slot itself remains in the row.
- The file defines subtitle and card-back-text styles, but the rendered screen does not use those elements in the current implementation.

## Edge cases and implementation details

- Repeatedly tapping a face-down card does not select it on the first tap; it reveals it. A subsequent tap selects it.
- The reveal list avoids duplicates because further taps on an already revealed card take the selection path instead of adding another reveal entry.
- If a choice index does not resolve to a card, the handler returns without changing the deck or selecting anything.
- Once `selectedIndex` is non-null, the handler returns immediately for every card, preventing multiple rewards from one screen visit.
- The deck append happens before the animation and before navigation. If navigation is interrupted after selection, the card has already been added.
- When the screen loses focus, the focus-effect cleanup cancels a still-pending route timeout. The chosen card is not rolled back. When the screen gains focus again, reset clears the selection and reveals, returns animations to zero, and deals a new random offer.
- On mount, `cardChoices` is initialized once, then the focus effect resets it again when focused. Consequently, the first visible offer may be the focus-reset offer rather than the initial state-generated offer.
- The animation lasts 500 ms, while map navigation is scheduled for 1500 ms. The navigation delay is independent; it does not wait for an animation callback.
- There is no validation that the chosen card is unique relative to the existing run deck. Duplicate card names in the run deck are allowed.
- The map route timeout is cleared when the focus effect cleans up or resets, but is not cleared explicitly when it fires. The callback replaces the route with `/(tabs)/map`.

## Source review

The rules above were checked against `app/(tabs)/newcard.tsx`, `app/cards.ts`, and `app/game-state.tsx`. They reflect the actual source catalog used for offers, three-card Fisher–Yates selection, reveal-on-first-tap and choose-on-second-tap behavior, immediate append to the deck, animation and route delays, and focus-based reset.
