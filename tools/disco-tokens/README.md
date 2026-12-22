# disco-ui colours for this kit

disco-ui (`locus-taxy/disco-ui`, `packages/disco-ui/src/styles/tokens.css`) is the single
source of truth for colours. This folder turns it into the kit's colours. Nothing here is
hand-tuned: change the source or `mapping.json`, then regenerate.

**Choosing a colour for a screen? Read [`USING-COLOURS.md`](USING-COLOURS.md).** This page is about how the
values are generated.

| File | What |
|---|---|
| `USING-COLOURS.md` | Which colour to use for what, in light and dark. |
| `tokens.css` | Pinned copy of disco-ui's tokens. Never edit it here. |
| `SOURCE` | The disco-ui commit `tokens.css` was copied from. |
| `tailwind-colors.css` | Pinned copy of the Tailwind v4 palette steps the kit uses, from the `tailwindcss` version disco-ui locks. disco-ui's own tokens are steps of this palette (zinc, indigo, red, amber), so it is the primitive layer under them. Never edit it here. |
| `mapping.json` | Which value each kit colour takes, in three sections: `semantic` (kit roles such as `Primary/Main` mapped to disco-ui roles), `palette` (the kit's ramps: `Purple/500`, `Grey/200`, …) and `follows` (every other kit role, tied to a ramp step or a disco-ui status token). Each entry names one source: `token` (disco-ui), `tw` (a Tailwind step), `oklch` (a generated value) or `kit` (another mapped colour), plus an optional `alpha`. White, Black and Brand keep their values. |
| `gen_disco_tokens.py` | The generator. Standard library only. |

This folder is identical in `encore-mobile-ui-library-android` and
`encore-mobile-ui-library-ios`. Change both in the same pair of PRs, on the same branch name.
`--check` enforces it: after checking this kit's generated colours it compares the folder with the
other kit's copy on GitHub (through `gh`), on the branch of the same name if there is one, else
master, and fails on any difference. When the other kit cannot be read (`gh` not signed in, a
network error, GitHub briefly failing) it says the comparison was skipped rather than reporting drift;
only a file GitHub says is not there counts as missing.
`--pair <other kit checkout>` compares with a local checkout instead; `--no-pair` skips it.

## Commands (from the repo root)

```bash
python3 -I tools/disco-tokens/gen_disco_tokens.py                          # regenerate
python3 -I tools/disco-tokens/gen_disco_tokens.py --check                  # exit 1 if stale or the kits differ
python3 -I tools/disco-tokens/gen_disco_tokens.py --pair ../encore-mobile-ui-library-ios   # compare with a local checkout
python3 -I tools/disco-tokens/gen_disco_tokens.py --update-from ../disco-ui  # take disco-ui's current tokens
python3 -I tools/disco-tokens/gen_disco_tokens.py --update-tailwind-from ../disco-ui/node_modules/tailwindcss/theme.css
```

Each run prints the contrast of the key text/background pairs.

## How the palette was chosen

Each step of the kit's ramps (`Grey`, `Purple`, `Blue`, `LightBlue`, `Green`, `Yellow`,
`Orange`, `Red`, steps 50–900) took the first of these that fits:

1. **A disco-ui token with the same value** (`status: direct`). disco-ui's status tokens are
   the kit's old 100, 500 and 800 steps (`Blue/500` is `status-blue-bold`), so these steps do
   not change.
2. **A Tailwind step at the same lightness** (`tw`, `status: generated`), from the Tailwind
   family nearest the kit's hue: zinc, purple, blue, sky, green, yellow, orange and red, all
   within 7° of hue. Same lightness, within 0.02 OKLCH L, keeps every text-on-tint contrast
   as it was.
3. **Otherwise, a generated value** (`oklch`, `status: generated`): that Tailwind family's hue
   and chroma, read off its ramp at the kit step's own lightness and clipped to sRGB. Tailwind
   ramps stop at L≈0.26, so the kit's darker 800–900 steps and its bunched light yellows
   are generated.

The `A*` and `B*` variants are the 500 and 200 steps at the kit's own alpha.
`Primary/*` follows disco-ui indigo and `Warning/*` follows amber, because their `Main`
colours already do.

## What it writes

- **Android:** `res/values/colors_disco.xml` holds every disco token as `disco_*`, the Tailwind
  steps in use as `tw_*`, and every mapped kit colour, as an alias where it can be
  (`<color name="primary_main">@color/disco_primary</color>`) and a value where it can't
  (generated and alpha colours). The mapped names are removed from `colors_semantic.xml` and
  `colors.xml`. `theme/DiscoTokens.kt` holds
  light and dark values, the status palette and radii for Compose theming (`DiscoTheme`).
- **iOS:** asset catalogs cannot alias, so the generator writes the token's value into each
  mapped colour set's `Contents.json`, with the dark value as its dark appearance. `Common/DiscoTokens.swift` holds light and dark values,
  the status palette and radii.

### Dark values

`mapping.json`'s `dark` section says what each kit colour is in dark mode. The rules follow the usual
Tailwind and Material practice and are checked by the contrast report the script prints:

- Accents (primary, success, info, error, secondary) use a lighter step, mostly 400, with dark text on
  them. disco-ui's dark `--primary` is darker than its light one and cannot be read as text, so
  `primary_main` takes disco-ui's `--link` (#7C86FF) instead.
- Ramp steps are mirrored: 50 becomes 950, 100 becomes 900, and so on.
- The screen is `--background` and the cards on it are `--card`, one step lighter.

On Android these are `values-night` resources, so an app only gets them when it turns night mode on.
An app that must stay light has to say so (`UiModeManager.setApplicationNightMode(MODE_NIGHT_NO)`).
On iOS they are the colour sets' dark appearance, which follows the device setting. An app that must stay
light needs `UIUserInterfaceStyle` = `Light` in its Info.plist (or `overrideUserInterfaceStyle` on its
windows). All dark values need design sign-off.

## The guard

A unit test in each kit (`DiscoTokensFreshnessTest`) fails when the generated files no longer
match `tokens.css`, `tailwind-colors.css`, `mapping.json` and the script, or when someone edits a generated file by
hand. Neither kit has CI, so run the tests before merging.
