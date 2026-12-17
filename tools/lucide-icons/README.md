# Lucide icons

The kit draws its icons from [Lucide](https://lucide.dev), the icon set disco-ui
uses on the web, at the same version (lucide-react 1.14.0). Every kit icon keeps
its name, size and colour, so code and server-driven cards that ask for an icon by
name keep working. This folder is identical in the Android and iOS kits.

| File | What it is |
|---|---|
| `mapping.json` | Every kit icon, the Lucide icon it maps to, its status, and whether the kit swaps it today (`swap`). |
| `lucide/` | The Lucide icons the mapping names, copied from lucide-react 1.14.0, with Lucide's ISC licence. |
| `gen_lucide_icons.py` | Rewrites each swapped icon's drawing from `lucide/`. |

## Statuses

- **same**: Lucide has the same symbol. Swapped, except the *held* icons below.
- **close**: Lucide has a related symbol, but the shape or a badge differs. Design
  decides each one; set `swap` to `true` once agreed.
- **custom**: no Lucide equivalent (rider helmet, crossdock, CO2, return stages).
  These stay as they are until redrawn on Lucide's grid: 24px, 2px stroke, round
  caps and joins.
- **not-an-icon**: launcher art, the logo and empty-state illustrations. They stay.

**Held icons.** Some same-symbol icons are one half of a filled/outline pair
(`heart` / `heart_outline`, `star_filled` / `star_outline`, `lock` / `lock_outline`
and so on). Lucide has outlines only, so swapping both would draw them the same and
lose the state the pair shows. They carry `"held"` in `mapping.json` and wait for a
design decision on how a selected icon looks.

## Commands

```bash
python3 tools/lucide-icons/gen_lucide_icons.py          # rewrite swapped icons
python3 tools/lucide-icons/gen_lucide_icons.py --check  # exit 1 if any is stale
```

To swap another icon, set `"swap": true` on it in `mapping.json` (add its SVG to
`lucide/` from the same Lucide version if missing) and run the script. To move to a
newer Lucide, copy the SVGs from that version's package, update `lucide_version`,
and run it. Copy this folder to the other kit after any change.

Generated files start with a `Generated from Lucide` comment. Edit this folder, not
those files.
