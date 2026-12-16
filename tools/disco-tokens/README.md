# disco-ui colours for this kit

disco-ui (`locus-taxy/disco-ui`, `packages/disco-ui/src/styles/tokens.css`) is the single
source of truth for colours. This folder turns it into the kit's colours. Nothing here is
hand-tuned: change the source or `mapping.json`, then regenerate.

| File | What |
|---|---|
| `tokens.css` | Pinned copy of disco-ui's tokens. Never edit it here. |
| `SOURCE` | The disco-ui commit `tokens.css` was copied from. |
| `mapping.json` | Which of the kit's colour names (`Primary/Main`, `Text/Secondary`, …) take which disco-ui token. `direct` means the same meaning in both systems; `proposed` is the nearest token and needs design sign-off. Unlisted names keep their current value. |
| `gen_disco_tokens.py` | The generator. Standard library only. |

The script and `mapping.json` are identical in `encore-mobile-ui-library-android` and
`encore-mobile-ui-library-ios`. Change both in the same pair of PRs.

## Commands (from the repo root)

```bash
python3 -I tools/disco-tokens/gen_disco_tokens.py                          # regenerate
python3 -I tools/disco-tokens/gen_disco_tokens.py --check                  # exit 1 if stale
python3 -I tools/disco-tokens/gen_disco_tokens.py --update-from ../disco-ui  # take disco-ui's current tokens
```

Each run prints the contrast of the key text/background pairs.

## What it writes

- **Android:** `res/values/colors_disco.xml` holds every disco token as `disco_*` and points
  each mapped kit colour at one (`<color name="primary_main">@color/disco_primary</color>`).
  The mapped names are removed from `colors_semantic.xml`. `theme/DiscoTokens.kt` holds
  light and dark values, the status palette and radii for Compose theming (`DiscoTheme`).
- **iOS:** asset catalogs cannot alias, so the generator writes the token's value into each
  mapped colour set's `Contents.json`. `Common/DiscoTokens.swift` holds light and dark values,
  the status palette and radii.

Only light values reach the kit's existing colour names, because neither kit supports dark
mode yet.

## The guard

A unit test in each kit (`DiscoTokensFreshnessTest`) fails when the generated files no longer
match `tokens.css`, `mapping.json` and the script, or when someone edits a generated file by
hand. Neither kit has CI, so run the tests before merging.
