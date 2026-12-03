# TwistWord Design Tokens (from Stitch)

Extracted from Stitch Design System (`TwistWord - Design System`) and screen HTML Tailwind configs.

## 1. Colors

| Token | Light | Dark | Role |
|---|---|---|---|
| `background` | `#FFF8F1` | `#17191C` | Main scaffold background |
| `onBackground` | `#202B42` | `#F8FAFC` | Primary text on background |
| `surface` | `#FFE9D6` | `#24282D` | Supporting cards, peach containers |
| `onSurface` | `#202B42` | `#F8FAFC` | Text on surface |
| `card` | `#FFFFFF` | `#24282D` | Elevated card background (spec `#FFFFFF` / `#24282D`) |
| `tile` | `#FFFFFF` | `#30353C` | Letter tile default background |
| `onTile` | `#202B42` | `#F8FAFC` | Letter tile text |
| `primary` | `#FF6B5E` | `#FF796E` | Coral primary actions, selected tiles |
| `onPrimary` | `#202B42` (or `#FFFFFF` on CTA) | `#17191C` | Text/icon on primary |
| `secondary` | `#FFA45B` | `#FFA45B` | Amber-peach secondary highlights, special tiles |
| `onSecondary` | `#202B42` | `#202B42` | Text on secondary |
| `accent` | `#263859` | `#F4F5EF` | Deep navy (light) / soft ivory (dark) |
| `onAccent` | `#FFFFFF` | `#17191C` | Text on accent |
| `completed` | `#D9F3E5` | `#25483C` | Completed level card background |
| `onCompleted` | `#202B42` | `#F8FAFC` | Text on completed card |
| `locked` | `#EDEBE8` | `#303238` | Locked level card / disabled surface |
| `onLocked` | `#5A657C` | `#94A3B8` | Text/icon on locked |
| `success` | `#22A06B` | `#4ADE80` | Valid word feedback |
| `onSuccess` | `#17191C` | `#17191C` | Text on success |
| `error` | `#E85B5B` | `#F87171` | Invalid word / error feedback |
| `onError` | `#17191C` | `#17191C` | Text on error |
| `muted` | `#5A657C` | `#94A3B8` | Secondary/muted text (note: higher contrast than spec `#92909A`) |
| `starEarned` | `#FBBF24` | `#FBBF24` | Gold earned stars |
| `starUnearned` | `#D6D3D1` | `#62666D` | Muted unearned stars |

## 2. Typography

Stitch uses **Fredoka** (display, headline, tile) and **Varela Round** (title, body, label).

| Role | Family | Size | Weight | Line Height | Letter Spacing |
|---|---|---|---|---|---|
| `displayLg` | Fredoka | 48 | 700 | 52 | -0.5 |
| `displayLgMobile` | Fredoka | 32 | 700 | 36 | -0.25 |
| `headlineLg` | Fredoka | 36 | 700 | 40 | -0.25 |
| `headlineLgMobile` | Fredoka | 28 | 700 | 32 | 0 |
| `tileLetter` | Fredoka | 28 | 700 | 32 | 0 |
| `titleMd` | Varela Round | 18 | 400 | 26 | 0.2 |
| `bodyMd` | Varela Round | 15 | 400 | 22 | 0.1 |
| `labelSm` | Varela Round | 12 | 400 | 16 | 0.4 |

## 3. Radii

- `sm`: `8.0`
- `default` (`md`): `12.0`
- `lg` (tile/card): `16.0`
- `xl` (container): `20.0`
- `xxl` (modal/halo): `28.0`
- `full` (pill/button): `9999.0`

## 4. Spacing (4/8pt scale)

- `xs`: `4.0`
- `sm`: `8.0`
- `md`: `16.0`
- `lg`: `24.0`
- `xl`: `32.0`
- `xxl`: `48.0`
- `pageMargin`: `24.0` (or `16.0` on compact 360px screens)

## 5. Shadows

- **Light Tile / Card:** `BoxShadow(color: Color(0x1F263859), blurRadius: 24, offset: Offset(0, 10), spreadRadius: -6)` + `BoxShadow(color: Color(0x24FFA45B), blurRadius: 10, offset: Offset(0, 4), spreadRadius: -2)`
- **Dark Tile / Card:** `BoxShadow(color: Color(0x73000000), blurRadius: 28, offset: Offset(0, 12), spreadRadius: -6)`
- **Primary Button (Light):** `BoxShadow(color: Color(0x59FF6B5E), blurRadius: 24, offset: Offset(0, 10), spreadRadius: -6)`

## 6. Motion

- `tileShift`: `450ms`, `Cubic(0.22, 1.0, 0.36, 1.0)`
- `loadingPulse`: `1400ms`, `Curves.easeInOut`
