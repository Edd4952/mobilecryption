# Totem View Rendering Rules

This document describes the reusable rendering components in `components/totem-view.tsx`. They display totem art and a sigil icon; they do not store an equipped totem or change gameplay state.

## Components

### `TotemView`

`TotemView` combines one head image and one body image vertically:

1. The head image is selected by `headClass`.
2. The body image is always the same totem-body asset.
3. The body sigil icon is drawn over the body image by `TotemBodyView`.

The supported head classes are Avian, Canine, Insect, Reptile, and Hooved. The type excludes Miscellaneous.

### `TotemBodyView`

`TotemBodyView` displays the shared body asset and overlays an icon for `bodySigilName`, when that name exists in `sigilsByName`. The icon is centered in the body view and does not capture pointer input.

## Constants and formulas

| Name | Value or formula | Meaning |
|---|---|---|
| `TOTEM_BODY_SIGIL_SIZE` | `24` | Fallback icon size before the body container reports a height. |
| `TOTEM_VIEW_SIGIL_SIZE_RATIO` | `0.34` | Ratio used to derive the body sigil icon size from container height. |
| Default `TotemView` size | `80` | Width of the assembled totem when no size is supplied. |
| Head height | `round(size)` | Rendered head image height. |
| Body height | `round(size)` | Rendered body view height. |
| Total height | `headHeight + bodyHeight` | Outer totem height; total is approximately twice the given size. |
| Default body sigil size | `round(containerHeight × 0.34)` when measured height is positive; otherwise `24` | Dynamically scales the icon unless explicitly overridden. |
| Default sigil color | `#ff0000` | Body sigil icon color. |
| Default sigil offset | X `-2`, Y `18` | Translation applied to center overlay. |

`size` is not clamped. `Math.round` is applied to the head and body heights, while the outer width remains exactly `size`.

## Assets and icon lookup

| Head class | Asset |
|---|---|
| Avian | `totem_avian_img.png` |
| Canine | `totem_canine_img.png` |
| Insect | `totem_insect_img.png` |
| Reptile | `totem_reptile_img.png` |
| Hooved | `totem_hooved_img.png` |

All bodies use `totem_body_img.png`. The body sigil name is looked up in `sigilsByName`:

- If not found, the body background remains visible but no icon is overlaid.
- If the sigil uses FontAwesome6, that icon library renders it.
- All other sigils use MaterialCommunityIcons.

Images use `expo-image` with `contentFit="fill"`, so the source image is stretched to the requested dimensions rather than cropped to preserve its original aspect ratio.

## Props and state variables

### `TotemView` props

| Prop | Meaning |
|---|---|
| `headClass` | Required supported totem head class; selects the head image. |
| `bodySigilName` | Required sigil name for the body overlay. |
| `size` | Optional width and per-part height; defaults to 80. |
| `sigilOffsetX` | Declared optional prop, but currently not read or passed to `TotemBodyView`. |
| `sigilOffsetY` | Declared optional prop, but currently not read or passed to `TotemBodyView`. |

### `TotemBodyView` props

| Prop | Meaning |
|---|---|
| `bodySigilName` | Required name used to find the displayed sigil. |
| `sigilSize` | Optional explicit icon size. |
| `sigilColor` | Optional icon color; defaults to red. |
| `sigilOffsetX` / `sigilOffsetY` | Optional overlay translations; default to -2 and 18. |
| `style` | Optional container style controlling body dimensions and layout. |

### Component state and derived values

| Value | Component | Purpose |
|---|---|---|
| `containerHeight` | `TotemBodyView` local React state, initially 0 | Updated from the body's `onLayout` event. Used to calculate an automatic icon size. |
| `sigilSize` | `TotemBodyView` derived value | Uses `sigilSize` prop when provided; otherwise uses the height ratio after measurement or the fallback size before measurement. |
| `sigilIcon` | `TotemBodyView` derived render element | Icon element for a known sigil; `null` for an unknown name. |
| `headHeight` | `TotemView` local value | Rounded `size`. |
| `bodyHeight` | `TotemView` local value | Rounded `size`. |
| `totalHeight` | `TotemView` local value | Sum of head and body heights. |
| `HEAD_IMAGES` | Module constant | Head-class-to-asset lookup table. |
| `BODY_IMAGE` | Module constant | Shared body image asset. |
| `styles.fill` | Shared style | Makes body image fill the container width and height. |
| `styles.sigilOverlayCenter` | Shared style | Absolute-fill layer that centers the sigil icon. |

There is no game state or interaction state in either component. The only React state is the measured body-container height.

## Layout and render order

`TotemView` returns an outer view of width `size` and height `round(size) + round(size)`. It renders the head image first, then a body view of width `size` and height `round(size)`.

`TotemBodyView` renders:

1. The body image filling the styled container.
2. If the sigil resolves, an absolute overlay that ignores pointer events, centers the icon, and applies the configured X/Y translation.

When the two offset values are both zero, no transform is applied. If either is nonzero, both translations are applied in order.

## Edge cases and implementation details

- The icon uses the 24-unit fallback until the body view receives a positive measured height. If no explicit size is supplied, a later layout update recalculates it from `round(containerHeight × 0.34)`.
- An explicit `sigilSize` takes precedence over layout-based sizing, including if the body view later resizes.
- Changing the body style height updates local measured height through `onLayout`, which can change the computed sigil size.
- An unknown sigil name does not throw in this component; it omits the icon while retaining the body image.
- A head class outside the five-key lookup is prevented by the TypeScript prop type, but there is no runtime fallback image for invalid data.
- `TotemView` declares `sigilOffsetX` and `sigilOffsetY`, but does not use them. Callers that pass these props to `TotemView` do not affect icon placement. To control offsets, pass them to `TotemBodyView` directly.
- The head and body images are stretched to exact dimensions. Their original artwork proportions are not preserved by `contentFit="fill"`.
- The body container needs a measurable layout height for proportional icon sizing; before measurement, its fallback is used.
- The overlay has `pointerEvents="none"` so touch handling passes through it to the surrounding view.

## Source review

The rules above were checked against `components/totem-view.tsx`, the head class type and sigil lookup in `app/cards.ts`, and the screen usage in `app/(tabs)/totem.tsx`. They reflect the selected assets, sizing constants, layout-measured icon scale, fallback rendering, and the unused offset props on `TotemView`.
