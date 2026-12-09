"""Generate qml/theme/Palette.js: Material 3 colour roles for the nine accents, dark and light.

    python -m pip install materialyoucolor        # MIT, Python port of material-color-utilities
    python scripts/gen_palette.py

The roles follow the M3 "tonal spot" recipe with more colour (primary chroma 48, secondary 26, tertiary hue+60 /
chroma 38, neutral 8, neutral variant 12; stock tonal spot is 36 / 16 / 24 / 6 / 8, raised for the pastel look) with the standard tone mapping. `white` and `black` have
no hue: they use pure grey palettes, with the primary tone shifted so that "white" reads light on
dark mode and mid grey on light mode, and "black" the other way round (the same behaviour the
old Basic-style swatches had).

Exits non-zero if any text/background pair is below WCAG 4.5:1.

Flow (each step prints ==> [n/3]):
    1 build the M3 roles for every accent x (dark, light)
    2 check the WCAG contrast of each text/background pair, stop if any is below 4.5:1
    3 write qml/theme/Palette.js
"""
import sys
from pathlib import Path

from materialyoucolor.hct import Hct
from materialyoucolor.palettes.tonal_palette import TonalPalette

OUT = Path(__file__).resolve().parent.parent / "qml" / "theme" / "Palette.js"

# Accent name -> seed colour (the swatch `preview` colours); None = neutral grey.
SEEDS = {
    "red": 0xFF4D4D, "orange": 0xFF8A1F, "yellow": 0xE4FF1A, "green": 0x3DDC84,
    "blue": 0x2F9BFF, "indigo": 0x7B6CFF, "violet": 0xC264FF, "white": None, "black": None,
}
# Neutral accents: (dark primary tone, light primary tone)
NEUTRAL_PRIMARY_TONE = {"white": (90, 45), "black": (60, 20)}

ERROR = {
    "light": {"error": "#B3261E", "onError": "#FFFFFF", "errorContainer": "#F9DEDC", "onErrorContainer": "#410E0B"},
    "dark": {"error": "#F2B8B5", "onError": "#601410", "errorContainer": "#8C1D18", "onErrorContainer": "#F9DEDC"},
}


def argb_hex(v: int) -> str:
    return "#%06X" % (v & 0xFFFFFF)


def luminance(hexcolor: str) -> float:
    def lin(c):
        c /= 255
        return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4
    r, g, b = (int(hexcolor[i:i + 2], 16) for i in (1, 3, 5))
    return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)


def contrast(a: str, b: str) -> float:
    la, lb = sorted((luminance(a), luminance(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


def palettes_for(name: str):
    seed = SEEDS[name]
    if seed is None:
        p = TonalPalette.from_hue_and_chroma(0, 0)
        s = t = n = nv = p
    else:
        hue = Hct.from_int(0xFF000000 | seed).hue
        p = TonalPalette.from_hue_and_chroma(hue, 48)
        s = TonalPalette.from_hue_and_chroma(hue, 26)
        t = TonalPalette.from_hue_and_chroma((hue + 60) % 360, 38)
        n = TonalPalette.from_hue_and_chroma(hue, 8)
        nv = TonalPalette.from_hue_and_chroma(hue, 12)
    return p, s, t, n, nv


def roles(name: str, mode: str) -> dict:
    p, s, t, n, nv = palettes_for(name)
    hx = lambda pal, tone: argb_hex(pal.get_hct(tone).to_int())
    dark = mode == "dark"
    if dark:
        ptone = NEUTRAL_PRIMARY_TONE[name][0] if name in NEUTRAL_PRIMARY_TONE else 80
        r = {
            "primary": hx(p, ptone), "onPrimary": hx(p, 10 if ptone >= 60 else 100),
            "primaryContainer": hx(p, 30), "onPrimaryContainer": hx(p, 90),
            "secondary": hx(s, 80), "onSecondary": hx(s, 20),
            "secondaryContainer": hx(s, 30), "onSecondaryContainer": hx(s, 90),
            "tertiary": hx(t, 80), "onTertiary": hx(t, 20),
            "surface": hx(n, 6), "surfaceContainerLowest": hx(n, 4), "surfaceContainerLow": hx(n, 10),
            "surfaceContainer": hx(n, 12), "surfaceContainerHigh": hx(n, 17), "surfaceContainerHighest": hx(n, 22),
            "onSurface": hx(n, 90), "onSurfaceVariant": hx(nv, 80),
            "outline": hx(nv, 60), "outlineVariant": hx(nv, 30),
        }
    else:
        ptone = NEUTRAL_PRIMARY_TONE[name][1] if name in NEUTRAL_PRIMARY_TONE else 40
        r = {
            "primary": hx(p, ptone), "onPrimary": hx(p, 100 if ptone <= 50 else 10),
            "primaryContainer": hx(p, 90), "onPrimaryContainer": hx(p, 10),
            "secondary": hx(s, 40), "onSecondary": hx(s, 100),
            "secondaryContainer": hx(s, 90), "onSecondaryContainer": hx(s, 10),
            "tertiary": hx(t, 40), "onTertiary": hx(t, 100),
            "surface": hx(n, 98), "surfaceContainerLowest": hx(n, 100), "surfaceContainerLow": hx(n, 96),
            "surfaceContainer": hx(n, 94), "surfaceContainerHigh": hx(n, 92), "surfaceContainerHighest": hx(n, 90),
            "onSurface": hx(n, 10), "onSurfaceVariant": hx(nv, 30),
            "outline": hx(nv, 50), "outlineVariant": hx(nv, 80),
        }
    r.update(ERROR[mode])
    return r


PAIRS = [("onPrimary", "primary"), ("onPrimaryContainer", "primaryContainer"),
         ("onSecondary", "secondary"), ("onSecondaryContainer", "secondaryContainer"),
         ("onTertiary", "tertiary"), ("onError", "error"), ("onErrorContainer", "errorContainer"),
         ("onSurface", "surface"), ("onSurface", "surfaceContainerHighest"),
         ("onSurfaceVariant", "surfaceContainerHigh"), ("primary", "surface")]


def main() -> int:
    print("==> [1/3] Building colour roles")
    all_roles = {name: {m: roles(name, m) for m in ("dark", "light")} for name in SEEDS}
    print("==> [2/3] Checking contrast (WCAG 4.5:1)")
    worst, bad = 99.0, []
    for name, modes in all_roles.items():
        for mode, r in modes.items():
            for fg, bg in PAIRS:
                c = contrast(r[fg], r[bg])
                worst = min(worst, c)
                if c < 4.5:
                    bad.append(f"{name}.{mode}: {fg} on {bg} = {c:.2f}")
    if bad:
        print("contrast below 4.5:1:\n  " + "\n  ".join(bad), file=sys.stderr)
        return 1

    print(f"==> [3/3] Writing {OUT.name}")
    lines = ["// GENERATED by scripts/gen_palette.py - do not edit by hand.",
             "// Material 3 colour roles per accent name and mode.", ".pragma library", "", "var palettes = {"]
    for i, (name, modes) in enumerate(all_roles.items()):
        lines.append(f'    "{name}": {{')
        for j, mode in enumerate(("dark", "light")):
            body = ", ".join(f'{k}: "{v}"' for k, v in modes[mode].items())
            lines.append(f"        {mode}: {{ {body} }}" + ("," if j == 0 else ""))
        lines.append("    }" + ("," if i < len(all_roles) - 1 else ""))
    lines.append("}")
    OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"ok: {len(all_roles) * 2} palettes, min contrast {worst:.2f}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
