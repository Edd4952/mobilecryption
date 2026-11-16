# Totem Rules

This document describes the totem offer and assembly screen in `app/(tabs)/totem.tsx`, checked against the totem state in `app/game-state.tsx` and the sigil catalog in `app/cards.ts`.

## Purpose

A totem consists of one animal-class head and one sigil body. The totem screen has two stages:

1. **Offer stage:** choose one of three offered parts, which adds it to the collection.
2. **Assembly stage:** choose any collected head and any collected sigil body, preview the combination, then confirm it as the active totem.

The active totem grants its body sigil to player cards whose class matches the active head class. That effect is applied in battle; this screen only collects parts and equips the pair.

## Constants and formulas

| Name | Value or formula | Meaning |
|---|---|---|
| `TOTEM_HEAD_CLASSES` | Avian, Canine, Insect, Reptile, Hooved | Eligible animal-class heads. Miscellaneous is excluded. |
| Offer count | 3 parts | Each offer contains exactly three parts. |
| Offer composition | 50% chance of 2 heads + 1 body; otherwise 1 head + 2 bodies | The mix is selected by `Math.random() < 0.5`. |
| Head offer selection | Shuffle the 5 head classes, then take the first 1 or 2 | Heads in one offer are distinct. |
| Body offer selection | Shuffle the names in `sigils`, then take the first 1 or 2 | Sigil bodies in one offer are distinct. |
| Offer display order | Shuffle the selected parts | The screen does not group heads and bodies in a fixed order. |
| Head icon list | One icon/image for each eligible head class | Used for offer cards and assembly choices. |
| Confirmation fall distance | `windowHeight + 120` | The preview totem moves downward offscreen. |
| Confirmation animation | 600 ms, cubic ease-in | Animation used when confirming the active totem. |
| Post-animation route delay | 400 ms | Additional wait before replacing the screen with the map. |

All shuffles use Fisher–Yates on a copied array: for each index from the end down to 1, choose a random index from 0 through the current index and swap those entries. Randomness is not seeded.

## Offer stage

When the screen is in offer phase and the saved offer list is empty, it creates a new offer:

- Either two unique heads and one unique sigil body, or one unique head and two unique sigil bodies.
- The specific head and body values are selected randomly from their respective lists.
- The final three parts are shuffled, so their display order does not reveal whether they are heads or bodies.

The offer's part type is visible: head offers show an animal head image; body offers show the sigil body. Tapping a part collects it. Any currently equipped head and body are also added to the corresponding collection if they are not already there. The chosen part is added only if it is not already collected. The current offer is then cleared.

After collecting the offer, the screen determines whether the player has at least one head and at least one body, counting both collected parts and the currently equipped parts:

- If either side is missing, the screen replaces itself with the map.
- If both are available, the screen stays open and moves to assembly.

The offer can provide only one part per visit. If the player lacks both a head and a body, one selection will still leave one side missing, so the visit ends and the player must obtain another totem opportunity.

If an offer is already stored when offer phase begins, the screen reuses it rather than generating a new one. Ordinarily, choosing an offer clears it before leaving the stage.

## Assembly stage

Assembly displays all available heads and bodies. The player can select one head and one body in either order. A preview opens as soon as both selections exist.

Available parts include:

- All entries in `collectedHeads`, plus the currently equipped head if it is valid and not already in the list.
- All entries in `collectedBodies`, plus the currently equipped body if nonempty and not already in the list.

Selecting a different head or body updates that side of the preview. The preview can be dismissed by tapping outside it or using the system back action; dismissal does not clear the selected indices. Selecting parts again can reopen the preview.

Tapping the preview confirms the pair. The selected head and body become the active totem, the saved offer is cleared, and the preview animates down. After the 600 ms animation and a further 400 ms delay, the screen replaces itself with the map.

## Totem effect in battles

The active totem is a pair: `headClass` and `bodySigilName`.

- The effect applies only if both values resolve to an existing head class and sigil.
- Only player cards receive it.
- A player's card must have a `class` exactly matching the totem head.
- The totem body sigil behaves as an additional battle sigil; it is not inserted into the card's stored `sigils` list by this screen.
- The totem effect is not granted to opponent cards.

## How the screen renders totems

The screen uses the reusable `TotemBodyView` to show each body offer and each body option in the assembly grid. It uses `TotemView` to show the selected head/body pair in the confirmation preview. Head images are selected from the same five supported classes used by the offer logic. The totem component sizing, icon lookup, body layout measurement, and rendering edge cases are documented separately in [totem-view-spec.md](./totem-view-spec.md).

The offer row displays three square cards in a vertical column at 50% of the screen's available width. Head offers show the class image; body offers show the shared body artwork with its sigil icon. In the assembly grid, a selected head or body gets a thicker gold border. The preview is a modal over a dark backdrop; tapping outside closes it unless confirmation is in progress.

When confirming, the preview totem moves downward by the window height plus 120 layout units over 600 ms with cubic ease-in. The active head and body are saved immediately, before the animation completes. After the animation, the screen waits 400 ms and replaces itself with the map.

## Rendering state and implementation caveats

The screen uses the `fallY` animated value to translate the preview only. It resets this value to zero whenever a complete pair opens the preview. The shared body renderer has a measured container-height state that determines the default sigil icon size unless an explicit `sigilSize` is passed.

The `sigilOffsetX` and `sigilOffsetY` props declared by `TotemView` are not forwarded to its body component and therefore do not affect the assembled preview. The screen does not pass those props to `TotemView`; it does pass offsets explicitly to `TotemBodyView` in offer and grid rendering.

Some style definitions in the screen are currently unused, including the subtitle, completed-totem display, grid labels, and modal hint. They do not add additional game rules or visible elements.

## Every persistent totem state variable

The totem object is part of `gameRun` and is persisted with the run:

| Field | Type / default | Purpose |
|---|---|---|
| `headClass` | Card class or `null`; defaults to `null` | Currently equipped head. `Miscellaneous` is not a valid totem head. |
| `bodySigilName` | string or `null`; defaults to `null` | Currently equipped body sigil name. |
| `collectedHeads` | Card class array; defaults to `[]` | Heads collected for later assembly. Duplicate additions are prevented by the totem screen. |
| `collectedBodies` | string array; defaults to `[]` | Body sigil names collected for later assembly. Duplicate additions are prevented by the totem screen. |
| `offerParts` | Array of head/body offer objects; defaults to `[]` | Current offer, saved as either `{ kind: "head", key, value }` or `{ kind: "body", key, value }`. It is cleared after a part is chosen and after totem confirmation. |

When a new game is created, the totem state is empty. When saved state is loaded, missing totem fields receive defaults. Updating the active pair does not remove previously collected parts.

## Every screen-local state value

| Variable | Type / initial value | Purpose and updates |
|---|---|---|
| `isOfferPhase` | boolean, initially `true` | Chooses between offer UI and assembly UI. Set to true whenever the screen gains focus; set false after an offer part is chosen. |
| `pickedHeadIndex` | number or `null`, initially `null` | Selected index into the derived available-head list for assembly. |
| `pickedBodyIndex` | number or `null`, initially `null` | Selected index into the derived available-body list for assembly. |
| `previewVisible` | boolean, initially `false` | Controls preview modal visibility, subject to both selected parts existing. |
| `isConfirming` | boolean, initially `false` | Prevents repeated offer selection/confirmation while a totem is being confirmed. Set true on confirmation; reset on focus and after animation delay. |
| `fallY` | Animated value, initially 0 | Vertical translation for the preview totem. Reset to 0 when a complete pair opens its preview; animated on confirmation. |

## Derived values and helpers

| Value | Meaning |
|---|---|
| `totemState` | Current `gameRun.totem` object. |
| `offerParts` | Current persistent offer list from `totemState`. |
| `hasAnyHead` | True if at least one head is collected or a non-Miscellaneous head is equipped. |
| `hasAnyBody` | True if at least one body is collected or an active body name is set. |
| `canAssemble` | True only when `hasAnyHead` and `hasAnyBody` are both true. |
| `availableHeads` | Collected heads plus the valid active head if not already collected. |
| `availableBodies` | Collected bodies plus the active body name if not already collected. |
| `selectedHead` | The head at `pickedHeadIndex`, or `null` when absent/out of range. |
| `selectedBodySigilName` | The body at `pickedBodyIndex`, or `null` when absent/out of range. |
| `assembledParts` | UI list containing indexed head and body choices, with display labels and stable keys. |
| `TOTEM_HEAD_IMAGES` | Map from each eligible head class to its image asset. |
| `shuffle` | Returns a randomized copy without changing the input array. |
| `buildOfferParts` | Creates two heads/one body or one head/two bodies, then shuffles their order. |
| `onPickOffer` | Adds the current active pair and selected offer to their collections without duplicates, clears the offer, and leaves offer phase. |
| `openPreviewIfReady` | Resets the preview's vertical animation and opens it when both selected indices are non-null. |

## Focus and interaction order

Whenever this screen gains focus, it:

1. Enters offer phase.
2. Hides the preview.
3. Clears the confirming flag.

The offer-phase effect clears selected head/body indices, hides the preview, and clears confirming. If offer phase is active and no offer is stored, the screen generates and saves a new offer.

When focus is lost, cleanup hides the preview and clears the confirming flag so a modal/backdrop does not persist over a route transition. The cleanup does not clear the selected indices, collected parts, active totem, or offer in persistent run data.

## Edge cases and implementation details

- The offer is generated only when `isOfferPhase` is true and persistent `offerParts` is empty. A nonempty saved offer is reused.
- The offer uses the full `sigils` list, including sigils that may be situational or unusual as a totem body. The offer generator does not filter sigils by whether they are useful on all card classes.
- Head and body offers are unique within their respective offer portions because each source list is shuffled and sliced without replacement.
- Selecting an already-collected part does not add a duplicate. Existing active head/body parts are added to collections before the chosen offer part is processed.
- `hasAnyHead` excludes an active `Miscellaneous` head, but the type and offer list already exclude it. An active body is considered available whenever its name is truthy; it is not validated in that check.
- If both a head and body are already available, choosing an offer part keeps the player on the screen in assembly phase. The chosen part is still collected.
- If the player lacks one component after the offer choice, navigation to the map happens immediately; no animation or delay is used for this route.
- The offer callback closes over the derived `hasAnyHead`, `hasAnyBody`, and available lists from the current render when deciding whether to route. Collection updates are applied using the latest totem state through a functional update.
- Picking a head alone or body alone only marks that component. The preview opens only when both indices are non-null.
- Dismissing the preview leaves both picked indices intact. It can be reopened by choosing either part again (including the already-selected item), since that pick calls `openPreviewIfReady`.
- Confirming stores the active pair immediately, before the fall animation completes. If the screen is interrupted after that update, the totem remains equipped.
- The confirm animation completion callback schedules a 400 ms timeout, but that timeout is not stored or canceled. If the screen is unmounted during that interval, the callback may still attempt route replacement.
- The focus handler enters offer phase even if the run already has a complete totem; this can present another offer and then assembly rather than directly showing the current totem.
- The assembly UI shows the collected parts and a preview modal; it does not render a separate static completed-totem display.
- When the totem is confirmed, collected heads and bodies remain available and `offerParts` is emptied. The chosen head and body are also the active values.
- There is no explicit back/cancel action for leaving an offer unchosen or abandoning assembly. System navigation may leave the screen.
- Parts and active totem persist with the run; local picked indices, modal visibility, offer-phase flag, and animation state do not.

## Source review

The rules above were checked against `app/(tabs)/totem.tsx`, `app/game-state.tsx`, and `app/cards.ts`. They reflect offer construction, collection de-duplication, assembly availability, active-pair updates, focus behavior, animation and route timing, and the class-limited battle effect.
