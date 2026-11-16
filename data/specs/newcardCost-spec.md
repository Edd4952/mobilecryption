# New Card by Cost Rules

This document describes the cost-based card reward screen in `app/(tabs)/newcardCost.tsx`, checked against the card catalog in `app/cards.ts` and the deck update in `app/game-state.tsx`.

## Purpose

The screen offers three hidden cards. Each card back reveals its cost category through symbols: one, two, or three blood drops, or a bone icon. The player taps one card to reveal it, then taps that same card again to accept it. The accepted card is appended to the end of the run deck.

The four possible categories are Blood cost 1, Blood cost 2, Blood cost 3, and Bone cost. Zero-cost Blood cards and Blood-cost cards above 3 are not represented by a category in this screen.

## Constants and formulas

| Name | Value or formula | Meaning |
|---|---|---|
| `CARD_CHOICE_COUNT` | `3` | Number of choices offered. |
| `CARD_BASE_WIDTH` | `75` | Reference card width for aspect ratio. |
| `CARD_BASE_HEIGHT` | `100` | Reference card height for aspect ratio. |
| `CARD_ROUTE_DELAY_MS` | `1500` ms | Delay from confirming a card to replacing the screen with the map. |
| `CARD_EXIT_DURATION_MS` | `500` ms | Duration of each card exit animation. |
| Card width | `max(92, floor((screenWidth - 48 - 24) / 3))` | Responsive card width, with a 92-unit minimum and no upper limit. |
| Card height | `cardWidth × (100 / 75)` | Card aspect-ratio height. |
| Non-selected card exit offset | `-(screenHeight + cardHeight)` | Moves the two unchosen cards upward offscreen after the first tap. |
| Selected card exit offset | `screenHeight + cardHeight` | Moves the confirmed card downward offscreen. |
| Blood-back symbol count | 1, 2, or 3, matching the selected Blood category | Number of blood-drop icons shown on the back. |
| Shuffle | Fisher–Yates: for index `i` from end to 1, choose `floor(random × (i + 1))` and swap | Randomly reorders a copy of the supplied list. |

Random card selection uses `floor(Math.random() × pool.length)`. Randomness is not seeded.

## Cost categories and eligible cards

The pools are built from the main `cards` catalog with exact matches on both `costType` and `cost`:

| Category (`bucket`) | Eligibility rule | Current eligible cards |
|---|---|---|
| `blood-1` | `costType === "Blood"` and `cost === 1` | Stoat, Bullfrog, Sparrow, Cub, Fawn, Mantis, Porcupine, Ant, Alate, Skink |
| `blood-2` | `costType === "Blood"` and `cost === 2` | Wolf, Raven, Elk, Adder, Snapper |
| `blood-3` | `costType === "Blood"` and `cost === 3` | Bear |
| `bone` | `costType === "Bone"` | Coyote, Alpha |

These lists are calculated from the catalog at module load. If the catalog changes, eligibility changes with it. Miscellaneous cards in `miscCards` (such as Squirrel and Packrat) are not in the `cards` array used by these pools and are not offered here.

Bee has Blood cost 0 and is not offered. The Blood 4 category is not defined; the current catalog's cost-4 cards use Bone, so they are offered in the Bone category.

## Offer generation

When choices are generated:

1. Find the cost buckets whose pools are nonempty.
2. Shuffle a copy of those bucket names.
3. Take up to three buckets.
4. Choose one random card from each chosen bucket and clone the card and its sigils.

With the current catalog, all four buckets are available. Each offer therefore contains three distinct cost categories selected from four. The card within each category is random; the Bone category has two possible cards, while the current Blood 3 category has only Bear.

## Player flow

1. Three hidden card backs appear. Each shows its cost category: blood-drop icons or a bone icon.
2. The first tap selects a choice, reveals its face, and animates the other two choices upward and offscreen.
3. Tapping a different choice after selection has no effect.
4. Tap the selected revealed card a second time to confirm.
5. The selected card is appended to the run deck immediately and animates downward.
6. After 1.5 seconds, the screen replaces itself with the map.

There is no in-screen cancel, skip, or reroll action. The card face is revealed only after choosing its cost category.

## State variables and values

### Screen-owned state

| Variable | Type / initial value | Purpose and updates |
|---|---|---|
| `cardChoices` | `CardChoice[]`, initialized by `pickCardChoices()` | The bucket/card pairs shown. Replaced with fresh random choices whenever the screen gains focus. |
| `selectedIndex` | `number \| null`, initially `null` | Index of the revealed choice. The first tap sets it; it remains fixed until confirmation or focus reset. |
| `isResolvingSelection` | `boolean`, initially `false` | Blocks input after confirmation. Set to true immediately before appending the card; reset when the screen gains focus. |

Each `CardChoice` contains `bucket` (one of the four cost categories) and `card` (the selected catalog card).

### Refs and animation values

| Variable | Purpose |
|---|---|
| `routeTimeoutRef` | Stores the pending map-navigation timeout; cleared on focus reset and focus cleanup. |
| `cardTranslateY` | Three animated Y values, initially 0. They move unchosen choices upward and the confirmed choice downward. Reset to 0 on focus. |

### Derived values

| Variable | Purpose |
|---|---|
| `screenWidth` | Current window width used to calculate card width. |
| `screenHeight` | Current window height used in vertical exit offsets. |
| `cardWidth` | Memoized responsive width from the formula above. |
| `cardHeight` | Memoized height from the aspect-ratio formula above. |
| `cardsByBucket` | Catalog-derived card pools filtered by cost type and amount. |
| `availableBuckets` | Buckets with at least one eligible card. |
| `bloodCount` | For the card back: 1 for `blood-1`, 2 for `blood-2`, 3 for `blood-3`, and 0 for `bone`. |
| `isSelected` | Whether the rendered choice matches `selectedIndex`; only this choice shows its face. |

### Run data

`appendCardToDeck(card)` appends a shallow copy to the end of `gameRun.deck`. No existing card is removed or replaced. The offered card is separately cloned, including the sigil array and sigil objects. The screen does not change the map, trinkets, totem, map number, theme, or difficulty.

## Edge cases and implementation details

- The first tap reveals/selects the choice; the reward is granted only on the second tap of the same choice.
- Selecting another card after the first selection is ignored. The player cannot switch cost categories during that screen visit.
- While the choice resolves, all three pressables are disabled and the handler also checks the resolving flag.
- An invalid choice index returns without deck changes.
- `slice(0, 3)` means fewer than three choices would be rendered if future catalog changes leave fewer than three nonempty buckets. The current catalog has four.
- The card picker falls back to `pool[0]` if its random lookup is missing; the current available-bucket filter ensures each selected pool is nonempty.
- The card is appended before the exit animation and navigation timeout. Leaving after confirmation does not undo the deck update.
- Gaining focus resets animations, selections, and resolving state, generates a fresh offer, and cancels a pending route timeout. It does not reverse a card already appended.
- The initial state generates choices and the focus effect generates them again when the screen gains focus; the focus-generated offer is the one used after reset.
- Duplicate card names in the run deck are allowed. The reward is not checked against current deck contents.
- The screen uses only the main `cards` catalog, not the run deck or `miscCards`.
- The minimum width of 92 may exceed available horizontal space on a narrow display; no maximum width is applied.
- On the first tap, non-selected cards animate upward by `screenHeight + cardHeight`; on confirmation, the selected card animates down by the same distance. Animation lasts 500 ms. Map navigation is separately scheduled for 1500 ms later.
- The timer is cleared by focus cleanup or reset. If focus is lost after the append but before navigation, navigation is canceled, but the deck reward remains.

## Source review

The rules above were checked against `app/(tabs)/newcardCost.tsx`, `app/cards.ts`, and `app/game-state.tsx`. They reflect the exact bucket filters, available category selection, three-choice generation, two-tap reveal/confirm sequence, immediate deck append, animation and navigation timing, and focus-based reset behavior.
