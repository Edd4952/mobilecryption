# Card View Rendering Rules

This document describes how `components/card-view.tsx` renders a card. It is a presentation component: it displays card data and optional visual overlays, but does not change the card or implement combat.

## What is displayed

The card is drawn as a framed panel with:

1. Card name at the top.
2. Card image.
3. Cost symbols over the image.
4. Optional sigil overlays on the left or right of the image.
5. Damage, normal sigil icons, and health along the bottom.

The image is loaded from `card.image` with `expo-image` and uses `contentFit="cover"`. The card frame clips content that exceeds its bounds.

## Constants and sizing formulas

| Name | Value or formula | Meaning |
|---|---|---|
| `BASE_HEIGHT` | `100` layout units | Default reference card height. |
| `BASE_WIDTH` | `BASE_HEIGHT × (75 / 100) = 75` | Default reference card width and scaling baseline. |
| Resolved width | `width ?? BASE_WIDTH` | Uses the supplied width, otherwise 75. |
| Resolved height | `height ?? resolvedWidth × (BASE_HEIGHT / BASE_WIDTH)` | Uses explicit height or preserves a 75:100 width-to-height ratio. |
| Resolved scale | `scale ?? resolvedWidth / BASE_WIDTH` | Uses explicit scale or scales from the resolved width. |
| Normal sigil icon size | `(10 if card.sigils.length > 1 else 20) × resolvedScale` | Normal sigils use smaller icons when the card has more than one normal sigil. |
| Damage shown | `displayDamage ?? card.damage` | Optional display override; it does not alter the card. |
| Image region height | `40 × resolvedScale` | Height of the card image. |
| Name region height | `25 × resolvedScale` | Height of the card-name region. |
| Bottom info region height | `30 × resolvedScale` | Height of damage/sigils/health row. |
| Frame corner radius | `6 × resolvedScale` | Scales with card size. |
| Frame border | `2 × resolvedScale` | Scales with card size. |
| Sigil overlay border | `3 × resolvedScale` | Red/ cyan/ custom overlay border thickness. |
| Overlay vertical center | `top: 55%` of image wrapper | Approximate vertical placement for overlay sigils. |

The overall card width and height may be independently supplied, while scale is derived from width unless explicitly overridden. Therefore an explicit height that does not match the aspect ratio does not change the scale calculations.

## Cost display

The cost badge renders one symbol for each integer in `card.cost`:

- If `card.costType === "Bone"`, each symbol is a bone.
- For every other `costType` value, including missing or `"Blood"`, each symbol is a red blood drop.

The badge is positioned near the upper-right of the image. Bone symbols are rotated 90 degrees and translated left by `6 × resolvedScale`; each bone icon uses width `8` and size `16 × resolvedScale`. Blood drops use size `16 × resolvedScale`.

There is no special label for a zero-cost card; the badge simply has no symbols. The code does not validate that cost is a nonnegative integer.

## Damage, health, and normal sigils

- Damage shows `displayDamage` when it is not `null`/`undefined`; otherwise it shows the card's stored `damage`.
- Health always shows `card.health`.
- Normal sigil icons are rendered from `card.sigils` in their array order.
- An info pressable wraps the normal sigil row. It is disabled if no `onInfoPress` callback was supplied or if `card.sigils.length + bonusSigilNames.length` is zero.
- Pressing the sigil row invokes `onInfoPress(card)`.
- Bonus sigil names are not drawn in the bottom normal sigil row. Known bonus names are rendered separately as cyan left-side overlays.

Sigil icons use FontAwesome6 only when `sigil.iconLibrary === "FontAwesome6"`; otherwise they use MaterialCommunityIcons. A missing or unsupported icon name is passed to the selected icon component as supplied.

## Overlay rules

The component can receive three sources of overlays, combined in this order:

1. **Bonus sigil names on the card.** Each name is looked up in `sigilsByName`. Unknown names are ignored. Names already present in the card's normal sigil list are omitted. Remaining known bonus sigils appear on the left in cyan (`#00ffff`).
2. **Legacy single `overlaySigil` prop.** If supplied, it appears on the right in red (`#ff0000`).
3. **`overlaySigils` list prop.** Each entry appears on its requested side, defaulting to the left, and in its requested color, defaulting to white.

The single overlay prop is always a right-side red overlay. An entry in the list may independently choose `"left"` or `"right"` and any color. The overlay layer ignores pointer events.

Overlay icons are arranged vertically around their image-side position. For `n` overlays on one side, overlay `i` receives vertical offset:

`(i - (n - 1) / 2) × (sigilIconSize + 2 × resolvedScale)`

The overlay transform then applies `-sigilIconSize / 2 + offset` to center the group. Overlay icon size is the same as the normal sigil icon size, based only on the number of normal `card.sigils`.

Duplicate handling is limited: bonus names are filtered against normal sigil names, but duplicate bonus names are not removed from one another, and explicitly supplied overlays are not deduplicated against either card sigils or other overlays.

## Props and all component state/derived values

`CardView` accepts these props:

| Prop | Meaning |
|---|---|
| `card` | Required card data: name, image, damage, health, cost, cost type, normal sigils, and optional bonus sigil names. |
| `width` | Optional width override. |
| `height` | Optional height override. |
| `scale` | Optional size scale override. |
| `displayDamage` | Optional display-only damage override. |
| `overlaySigil` | Optional single right-side red overlay sigil. |
| `overlaySigils` | Optional list of overlay sigils with optional color and side. |
| `onInfoPress` | Optional callback when the normal sigil row is pressed. |

The component has no React `useState` state. Its memoized and local render values are:

| Value | Meaning |
|---|---|
| `resolvedWidth` | Supplied width or default 75. |
| `resolvedHeight` | Supplied height or width-derived height. |
| `resolvedScale` | Supplied scale or width-derived scale. |
| `bonusOverlaySigils` | Known bonus sigils not duplicated in normal sigils, formatted as left-side cyan overlays. Memoized from `card.bonusSigilNames` and `card.sigils`. |
| `sigilIconSize` | Normal and overlay icon size based on normal sigil count and scale. |
| `isBoneCost` | True only when cost type exactly equals `"Bone"`. |
| `renderedDamage` | Display override or stored damage. |
| `styles` | StyleSheet generated from current scale, width, height, and icon size. |
| `normalizedOverlaySigils` | Combined bonus, single-prop, and list-prop overlays. Memoized from overlay and card-related values. |
| `leftOverlays` / `rightOverlays` | Combined overlays grouped by side. |
| `renderSigilIcon` | Local rendering helper selecting FontAwesome6 or MaterialCommunityIcons. |

The generated styles also include fixed visual constants: white name border, brown card frame, white bottom-row border, and relative placement rules. They affect rendering only.

## Edge cases and implementation details

- The actual icon button contains only normal sigil icons. A card with bonus sigils but no normal sigils can have an enabled info button with an empty-looking normal sigil row; the callback still receives the card.
- An unknown bonus sigil name is not rendered, but its presence still contributes to the info button's enabled check because that check counts raw bonus-name entries.
- A duplicate bonus sigil matching a normal sigil is hidden as a bonus overlay. Multiple duplicate bonus entries without a corresponding normal sigil can all render.
- A bonus sigil is presented in cyan on the left; its color is a display convention, not a rule that changes gameplay.
- If `card.cost` is zero, the cost row is empty. A negative or non-integer cost is not normalized by this component.
- If `displayDamage` is zero, zero is shown because nullish coalescing is used; zero does not fall back to `card.damage`.
- `width`, `height`, and `scale` are not clamped. Very small, large, or mismatched values may cause clipping or layout overflow.
- If the card has no normal sigils, the normal icon size formula still chooses 20 times scale, though no normal icon is drawn.
- The image is cropped to cover the image region. Asset loading/failure behavior is provided by `expo-image`; this component defines no placeholder or error fallback.
- Card contents are clipped by `overflow: "hidden"` on the outer frame.
- `sigilIcon` and overlay UI do not affect the card object; all rendering is derived from props.

## Source review

The rules above were checked against `components/card-view.tsx` and the `Card`/`Sigil` definitions in `app/cards.ts`. They reflect the render order, default dimensions, cost-symbol selection, damage override, normal versus bonus sigil display, icon-library choice, overlay ordering, and info-button guard.
