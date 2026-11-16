# New Card by Class Rules

This document describes the class-based card reward screen in `app/(tabs)/newcardClass.tsx`, checked against the card catalog in `app/cards.ts` and the deck update in `app/game-state.tsx`.

## Purpose

The screen offers three hidden cards, each from a different animal class. The class is hinted by the icon on each card back. The player taps one card to reveal it, then taps that same card again to accept it. The chosen card is appended to the end of the run deck.

Only the five supported animal classes are offered: Avian, Canine, Insect, Reptile, and Hooved. Miscellaneous cards are not eligible.

## Constants and formulas

| Name | Value or formula | Meaning |
|---|---|---|
| `CARD_CHOICE_COUNT` | `3` | Number of class choices. |
| `CARD_BASE_WIDTH` | `75` | Reference card width for aspect ratio. |
| `CARD_BASE_HEIGHT` | `100` | Reference card height for aspect ratio. |
| `CARD_ROUTE_DELAY_MS` | `1500` ms | Delay from confirming a card to replacing the screen with the map. |
| `CARD_EXIT_DURATION_MS` | `500` ms | Duration of each card's exit animation. |
| Card width | `max(92, floor((screenWidth - 48 - 24) / 3))` | Responsive card width, with a 92-unit minimum and no upper limit. |
| Card height | `cardWidth × (100 / 75)` | Card aspect-ratio height. |
| Non-selected card exit offset | `-(screenHeight + cardHeight)` | Moves the other two card backs upward offscreen after the first tap. |
| Selected card exit offset | `screenHeight + cardHeight` | Moves the confirmed card down offscreen. |
| Shuffle | Fisher–Yates: for index `i` from end to 1, choose `floor(random × (i + 1))` and swap | Randomly reorders a copy of the supplied list. |

Each random card is selected by `floor(Math.random() × pool.length)`. Randomness is not seeded.

## Eligible classes and catalog cards

The screen builds a pool by filtering the main `cards` catalog for each class:

| Class bucket | Eligible catalog cards |
|---|---|
| Avian | Sparrow, Raven |
| Canine | Wolf, Coyote, Alpha, Cub |
| Insect | Mantis, Ant, Alate, Bee |
| Reptile | Bullfrog, Adder, Snapper, Skink |
| Hooved | Elk, Fawn |

These lists are derived from each card's `class` field. If the catalog changes, the choices change with it. Miscellaneous cards (including Stoat, Porcupine, Bear, Squirrel, and Packrat) are excluded.

## Offer generation

When choices are generated:

1. Find the available class buckets whose catalog pools are nonempty.
2. Shuffle a copy of those bucket names.
3. Take the first three buckets.
4. For each chosen bucket, select one card at random from that bucket's pool.
5. Clone the card and its sigil objects so the choice is independent of shared catalog data.

With the current catalog, all five buckets are available. Each offer therefore contains three distinct classes chosen from five. The specific card is independently random within each chosen class. There is one card per class in an offer; there are not multiple cards from the same class.

## Player flow

1. All three choices begin face down, with the class icon visible on each back.
2. The first tap on any choice selects it and reveals that card.
3. The other two cards animate upward and out of view. The selected card remains visible.
4. Tapping a different choice after the first selection has no effect.
5. Tap the selected, revealed card a second time to confirm.
6. The card is appended to the deck immediately. The selected card animates downward, and after 1.5 seconds the screen replaces itself with the map.

There is no in-screen cancel, skip, or reroll action. The class icon identifies only the class, not the individual card.

## State variables and values

### Screen-owned state

| Variable | Type / initial value | Purpose and updates |
|---|---|---|
| `cardChoices` | `ClassChoice[]`, initialized by `pickCardChoices()` | Three bucket/card pairs. Replaced with fresh random choices whenever the screen gains focus. |
| `selectedIndex` | `number \| null`, initially `null` | Index of the currently revealed choice. First tap sets it; it stays fixed until confirmation or focus reset. |
| `isResolvingSelection` | `boolean`, initially `false` | Prevents handling taps after confirmation. Set to true immediately before adding the card and navigating; reset on focus. |

Each `ClassChoice` contains `bucket` (one of the five class names) and `card` (the selected catalog card).

### Refs and animation values

| Variable | Purpose |
|---|---|
| `routeTimeoutRef` | Stores the pending navigation timeout. The timeout is canceled on focus-effect cleanup or reset. |
| `cardTranslateY` | Three `Animated.Value`s, all initialized to 0. They animate the two unchosen cards upward and the chosen card downward. Every focus reset sets all values back to 0. |

### Derived values

| Variable | Purpose |
|---|---|
| `screenWidth` | Current device/window width used to calculate card width. |
| `screenHeight` | Current device/window height used in the offscreen animation distances. |
| `cardWidth` | Memoized responsive width from the formula above. |
| `cardHeight` | Memoized height from the aspect ratio above. |
| `cardsByBucket` | Catalog-derived lists for the five eligible classes. |
| `availableBuckets` | The class buckets whose lists are nonempty. |
| `bucketIcons` | Display icon for each class: bird, dog, bug, tortoise, or horseshoe. |
| `isSelected` | Whether a rendered card's index equals `selectedIndex`; selected choices show their face, others show class backs. |

### Run data

`appendCardToDeck(card)` appends a shallow copy of the accepted card to `gameRun.deck`. It does not remove or replace cards. The `cloneCard` helper already copied the card's `sigils` when the offer was generated.

## Edge cases and implementation details

- The first tap only reveals/selects; it never awards the card. A second tap on the same choice is required.
- Once one choice is selected, taps on the other two are ignored. There is no way to switch selection without leaving and refocusing the screen.
- After confirmation, the `Pressable`s are disabled and the handler also guards against input while resolving, preventing multiple deck additions.
- If the requested choice index does not exist, the handler returns without changing state.
- All three buckets are available in the current catalog. If future catalog changes leave fewer than three nonempty buckets, `slice(0, 3)` returns fewer options rather than manufacturing additional choices.
- If a chosen bucket's pool were empty despite being in `availableBuckets`, the picker falls back to `pool[0]`; this would be undefined for an empty pool, but the available-bucket filter prevents that in ordinary execution.
- The deck append happens before the exit animation and navigation timeout. Leaving the screen after confirmation does not roll back the reward.
- The focus reset creates a fresh offer, clears selection/resolving state, resets animations, and cancels any pending route timeout. It does not undo a card already appended.
- `cardChoices` is generated once for initial React state and regenerated again by the focus effect when the screen gains focus.
- The screen only considers the `cards` catalog, not the run deck or `miscCards`. It does not prevent adding a card already present in the deck.
- At narrow widths, the minimum card width of 92 may exceed the width otherwise available. There is no maximum width clamp.
- Each non-selected card exits upward on the first tap; after confirmation the chosen card exits downward. Both animations use the native driver and last 500 ms. Navigation is scheduled independently for 1500 ms later.

## Source review

The rules above were checked against `app/(tabs)/newcardClass.tsx`, `app/cards.ts`, and `app/game-state.tsx`. They reflect the five class pools, random unique class selection, per-class random card selection, two-tap confirm flow, immediate deck append, animation offsets, and focus reset behavior.
