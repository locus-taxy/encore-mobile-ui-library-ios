#!/usr/bin/env python3
"""Redraw kit icons with Lucide, keeping every kit icon name.

mapping.json pairs each kit icon with a Lucide icon and says whether the kit
swaps it today ("swap": true). For each swapped icon this script rewrites the
kit's own drawing from the pinned Lucide SVG in lucide/:

  Android  AndroidUIKit/app/src/main/res/drawable/<name>.xml  (VectorDrawable)
  iOS      Assets.xcassets/L<Name>.imageset/<file>.svg          (stroke paths)

Names, sizes and colours stay as the kit had them, so code and server-driven
cards that ask for an icon by name keep working. Lucide shapes (circle, rect,
line, polyline, polygon, ellipse) are written as plain paths.

  python3 tools/lucide-icons/gen_lucide_icons.py          # write
  python3 tools/lucide-icons/gen_lucide_icons.py --check  # exit 1 if stale
"""
import argparse
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
MAPPING = HERE / "mapping.json"
LUCIDE = HERE / "lucide"
A_DRAWABLE = ROOT / "AndroidUIKit/app/src/main/res/drawable"
I_ASSETS = ROOT / "EncoreSwiftUiKit/EncoreSwiftUiKit/Assets/Assets.xcassets"
MARK = "Generated from Lucide"


def fmt(v):
    s = f"{v:.4f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def arc_ellipse(cx, cy, rx, ry):
    return (f"M{fmt(cx - rx)} {fmt(cy)}A{fmt(rx)} {fmt(ry)} 0 1 0 {fmt(cx + rx)} {fmt(cy)}"
            f"A{fmt(rx)} {fmt(ry)} 0 1 0 {fmt(cx - rx)} {fmt(cy)}Z")


def rect_path(x, y, w, h, rx, ry):
    if not rx and not ry:
        return f"M{fmt(x)} {fmt(y)}H{fmt(x + w)}V{fmt(y + h)}H{fmt(x)}Z"
    rx, ry = rx or ry, ry or rx
    a = f"A{fmt(rx)} {fmt(ry)} 0 0 1 "
    return (f"M{fmt(x + rx)} {fmt(y)}H{fmt(x + w - rx)}{a}{fmt(x + w)} {fmt(y + ry)}"
            f"V{fmt(y + h - ry)}{a}{fmt(x + w - rx)} {fmt(y + h)}H{fmt(x + rx)}"
            f"{a}{fmt(x)} {fmt(y + h - ry)}V{fmt(y + ry)}{a}{fmt(x + rx)} {fmt(y)}Z")


def lucide_paths(name):
    """[(path data, filled)] for one pinned Lucide icon."""
    svg = (LUCIDE / f"{name}.svg").read_text()
    out = []
    for tag, attrs in re.findall(r"<(path|circle|ellipse|rect|line|polyline|polygon)\b([^>]*)/>", svg):
        a = dict(re.findall(r'([\w-]+)="([^"]*)"', attrs))
        n = lambda k: float(a.get(k, 0))
        if tag == "path":
            d = a["d"]
        elif tag == "circle":
            d = arc_ellipse(n("cx"), n("cy"), n("r"), n("r"))
        elif tag == "ellipse":
            d = arc_ellipse(n("cx"), n("cy"), n("rx"), n("ry"))
        elif tag == "rect":
            d = rect_path(n("x"), n("y"), n("width"), n("height"), n("rx"), n("ry"))
        elif tag == "line":
            d = f"M{a['x1']} {a['y1']}L{a['x2']} {a['y2']}"
        else:
            nums = re.findall(r"-?\d*\.?\d+(?:e-?\d+)?", a["points"])
            if len(nums) % 2:
                sys.exit(f"lucide/{name}.svg: odd number of {tag} coordinates")
            pts = [f"{nums[i]} {nums[i + 1]}" for i in range(0, len(nums), 2)]
            d = "M" + "L".join(pts) + ("Z" if tag == "polygon" else "")
        out.append((d, a.get("fill") == "currentColor"))
    if not out:
        sys.exit(f"lucide/{name}.svg has no shapes")
    return out


def square(w, h):
    """Lucide draws on a square grid: a kit icon cropped to its glyph (4x16) gets the longer side."""
    num = lambda v: float(re.match(r"[\d.]+", v).group())
    if num(w) == num(h):
        return w, h
    return (w, w) if num(w) > num(h) else (h, h)


def snake(n):
    n = n[1:] if n.startswith("L") and n[1:2].isupper() else n
    return re.sub(r"(?<=[a-z0-9])(?=[A-Z])|(?<=[a-z])(?=[0-9])", "_", n).lower()


def first_colour(text, attrs):
    for attr in attrs:
        for c in re.findall(attr + r'="([^"]+)"', text):
            if c.lower() not in ("none", "#00000000", "transparent") and not c.startswith("url("):
                return c
    return None


def android(name, lucide, version):
    path = A_DRAWABLE / f"{name}.xml"
    old = path.read_text()
    w = re.search(r'android:width="([^"]+)"', old).group(1)
    h = re.search(r'android:height="([^"]+)"', old).group(1)
    w, h = square(w, h)
    colour = first_colour(old, ["android:strokeColor", "android:fillColor"]) or "@color/black"
    body = []
    for d, filled in lucide_paths(lucide):
        body.append(
            "    <path\n"
            f'        android:pathData="{d}"\n'
            f'        android:fillColor="{colour if filled else "#00000000"}"\n'
            f'        android:strokeColor="{colour}"\n'
            '        android:strokeWidth="2"\n'
            '        android:strokeLineCap="round"\n'
            '        android:strokeLineJoin="round"/>')
    text = ("<!-- " + f"{MARK} {version}: {lucide}. Edit tools/lucide-icons, not this file." + " -->\n"
            '<vector xmlns:android="http://schemas.android.com/apk/res/android"\n'
            f'    android:width="{w}"\n    android:height="{h}"\n'
            '    android:viewportWidth="24"\n    android:viewportHeight="24">\n'
            + "\n".join(body) + "\n</vector>\n")
    return path, text


def ios_sets():
    return {snake(p.name[:-9]): p for p in I_ASSETS.rglob("*.imageset")}


def ios(imageset, lucide, version):
    contents = json.loads((imageset / "Contents.json").read_text())
    files = [i["filename"] for i in contents["images"] if i.get("filename", "").endswith(".svg")]
    if not files:
        return None
    path = imageset / files[0]
    old = path.read_text()
    w = re.search(r'<svg[^>]*\swidth="([^"]+)"', old)
    h = re.search(r'<svg[^>]*\sheight="([^"]+)"', old)
    colour = first_colour(old, ["stroke", "fill"]) or "#000000"
    w, h = square(w.group(1) if w else "24", h.group(1) if h else "24")
    shapes = "".join(
        f'\n  <path d="{d}" fill="{colour if filled else "none"}"/>' for d, filled in lucide_paths(lucide))
    text = (f"<!-- {MARK} {version}: {lucide}. Edit tools/lucide-icons, not this file. -->\n"
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 24 24" fill="none" stroke="{colour}" '
            f'stroke-width="2" stroke-linecap="round" stroke-linejoin="round">{shapes}\n</svg>\n')
    return path, text


def outputs():
    m = json.loads(MAPPING.read_text())
    version = m["lucide_version"]
    swaps = {k: v["lucide"] for k, v in m["icons"].items() if v.get("swap")}
    for lucide in set(swaps.values()):
        if not (LUCIDE / f"{lucide}.svg").exists():
            sys.exit(f"mapping.json swaps to {lucide!r} but lucide/{lucide}.svg is missing")
    out = {}
    if (ROOT / "AndroidUIKit").is_dir():
        for name, lucide in swaps.items():
            if (A_DRAWABLE / f"{name}.xml").exists():
                p, t = android(name, lucide, version)
                out[p] = t
    elif I_ASSETS.is_dir():
        sets = ios_sets()
        for name, lucide in swaps.items():
            if name in sets:
                r = ios(sets[name], lucide, version)
                if r:
                    out[r[0]] = r[1]
    else:
        sys.exit(f"cannot tell the platform of {ROOT}")
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--check", action="store_true", help="exit 1 if a generated icon is out of date")
    args = ap.parse_args()
    out = outputs()
    stale = [p for p, t in out.items() if p.read_text() != t]
    if args.check:
        for p in stale:
            print(f"stale: {p.relative_to(ROOT)}")
        if stale:
            sys.exit("Lucide icons are out of date: run tools/lucide-icons/gen_lucide_icons.py")
        print(f"Lucide icons are up to date ({len(out)} icons)")
        return
    for p in stale:
        p.write_text(t := out[p])
    print(f"wrote {len(stale)} of {len(out)} icons")


if __name__ == "__main__":
    main()
