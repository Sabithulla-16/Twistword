# STITCH MCP WORKFLOW

How to use the Stitch MCP server as the visual source of truth.

## 1. Discover (do this once, at T0.2)

1. List the tools the Stitch MCP exposes; read each tool's name, description and input schema. **Never guess tool names or arguments.**
2. Find the TwistWord project (list projects → match by name "TwistWord").
3. List every screen in the project. For each, record in `docs/stitch/SCREEN_INDEX.md`:

   | # | Screen name | Stitch screen ID | Theme (light/dark) | Local files |
   |---|---|---|---|---|

   Expected screens (from the spec): Splash, Onboarding (3 pages), Home, Level Select, Rule Intro Popup, Game Screen, Pause Popup, Level Complete, Level Failed, Settings. There may also be dark variants and extra states; index everything.
4. Download for each screen, if the MCP supports it:
   - screenshot/image → `docs/stitch/<NN>_<name>.png`
   - generated HTML/CSS (or other code) → `docs/stitch/<NN>_<name>.html`
5. If a design system / theme / tokens tool exists, export it too.

## 2. Extract the design tokens (once)

From the screenshots + HTML/CSS, write `docs/stitch/DESIGN_TOKENS.md`:

- **Colors:** every color actually used, mapped to the spec palette (Light + Dark). Where Stitch deviates from the spec hex values, use Stitch's value for visuals and log the deviation.
- **Typography:** font family, sizes, weights and line heights per role (display, title, body, label, button, tile letter).
- **Radii:** card, modal, button, tile, chip, progress bar.
- **Spacing:** page padding, card padding, gaps, section spacing (as a 4/8-pt scale).
- **Elevation/shadows:** card, tile, modal, button (color, blur, offset).
- **Sizes:** button height, icon sizes, tile min/max, bottom-nav height, header height.

Then encode them in `lib/core/theme/` (`colors.dart`, `light_theme.dart`, `dark_theme.dart`, `app_theme.dart`, `app_spacing.dart`, `app_radius.dart`, `app_text_styles.dart`) as a `ThemeExtension` (e.g. `TwistColors`) so both themes share identical layout and only swap tokens.

## 3. Per-screen procedure (use for EVERY UI task)

1. Re-open the screen's screenshot (`docs/stitch/NN_name.png`) and HTML. If a tool exists to re-fetch the latest version, fetch it (design may have changed).
2. List the components in the screen (header, cards, buttons, illustrations, lists, nav).
3. Map each component to an existing shared widget; if one doesn't exist, **create it in `shared/widgets/`** (so later screens reuse it).
4. Build the screen with real state and logic (see `docs/TASKS.md` for what the screen must do).
5. Reproduce illustrations (mini grids, floating tiles, stars, rule visuals) with Flutter widgets/`CustomPainter` — not images.
6. Copy exact **text strings** from the design.
7. Compare to the screenshot: spacing, alignment, proportions, hierarchy, color roles. Fix differences.
8. Verify light + dark, 360×640 / 390×844 / 412×915, text scale 1.0 and 1.3, no overflow.

## 4. Translating Stitch code → Flutter

| Stitch/HTML/CSS | Flutter |
|---|---|
| Flex column/row | `Column`/`Row` + `Expanded`/`Flexible` |
| CSS grid | `GridView` / custom `Wrap` / `LayoutBuilder` math |
| `border-radius` | `BorderRadius` from `AppRadius` |
| `box-shadow` | `BoxShadow` from theme tokens |
| gradient (rare) | `LinearGradient`, only where the design uses it |
| absolute positioning | `Stack` + `Positioned` / `Align` |
| fixed px sizes | scale from the 390×844 reference using constraints; never rely on absolute pixels for the game grid |
| Material Symbols icons | `Icons.*` equivalents; if none, `CustomPainter`/`Icon` composition |

## 5. Fallbacks

- MCP unreachable / screen missing / export fails → build from `docs/DESIGN_SPEC.md` + the closest screens you do have; log `⚠️ ISSUE` and keep going.
- If dark variants of a screen are missing, derive them from the Light layout with Dark tokens from the spec.
- Never block the whole run because of a missing design asset.
