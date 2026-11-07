"""Checks design/ref/tokens.json against the Dart constants in shared/ui_kit.

Usage: python3 -I design/verify/parity.py [path/to/tokens.json]
Prints each mismatch and a final 'mismatches: N' line; exits 1 if N > 0.
"""

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
SRC = ROOT / "shared" / "ui_kit" / "lib" / "src"
DEFAULT_TOKENS = ROOT / "design" / "ref" / "tokens.json"

FONT_PACKAGE_PREFIX = "packages/ui_kit/"


def strip_comments(text):
    return re.sub(r"//[^\n]*", "", text)


def read_dart(relative):
    return strip_comments((SRC / relative).read_text())


def class_body(text, name):
    match = re.search(r"\bclass\s+" + re.escape(name) + r"\s*\{", text)
    if not match:
        raise SystemExit(f"class {name} not found")
    depth = 1
    index = match.end()
    while depth:
        char = text[index]
        if char == "{":
            depth += 1
        elif char == "}":
            depth -= 1
        index += 1
    return text[match.end() : index - 1]


def num(value):
    value = float(value)
    return int(value) if value == int(value) else value


def hex_from_argb(literal):
    digits = literal.upper().removeprefix("0X")
    alpha, rgb = digits[:2], digits[2:]
    return "#" + rgb if alpha == "FF" else "#" + rgb + alpha


def literal_colors(body):
    pattern = r"static const Color (\w+) = Color\(0x([0-9A-Fa-f]{8})\);"
    return {name: hex_from_argb(value) for name, value in re.findall(pattern, body)}


def color_aliases(body):
    pattern = r"static const Color (\w+) = (\w+)\.(\w+);"
    return {name: (cls, member) for name, cls, member in re.findall(pattern, body)}


def light_colors(text):
    literals = {}
    for cls in re.findall(r"\bclass\s+(App\w+Colors)\s*\{", text):
        literals[cls] = literal_colors(class_body(text, cls))
    resolved = {}
    for name, (cls, member) in color_aliases(class_body(text, "AppColors")).items():
        resolved[name] = literals[cls][member]
    return resolved


def dark_colors(text):
    return literal_colors(class_body(text, "AppDarkColors"))


def doubles(body):
    pattern = r"static const double (\w+) = (-?[\d.]+);"
    return {name: num(value) for name, value in re.findall(pattern, body)}


def spacing_tokens(text):
    return {"spacing/" + name: value for name, value in doubles(class_body(text, "AppSpacing")).items()
            if name != "minTouchTarget"}


def radius_tokens(text):
    out = {}
    for name, value in doubles(class_body(text, "AppShapes")).items():
        if name.startswith("radius"):
            short = name[len("radius") :]
            out["radius/" + short[0].lower() + short[1:]] = value
    return out


def shadow_lists(text):
    body = class_body(text, "AppShadows")
    out = {}
    for name, items in re.findall(r"static const List<BoxShadow> (\w+) = \[([^\]]*)\];", body):
        shadows = []
        for entry in re.findall(r"BoxShadow\((.*?)\n    \)", items, re.S):
            x, y = re.search(r"offset: Offset\(\s*(-?[\d.]+),\s*(-?[\d.]+)\s*\)", entry).groups()
            blur = re.search(r"blurRadius: (-?[\d.]+)", entry).group(1)
            spread = re.search(r"spreadRadius: (-?[\d.]+)", entry)
            r, g, b, a = re.search(
                r"Color\.fromRGBO\(\s*(\d+),\s*(\d+),\s*(\d+),\s*([\d.]+)\s*\)", entry
            ).groups()
            shadows.append(
                {
                    "x": num(x),
                    "y": num(y),
                    "blur": num(blur),
                    "spread": num(spread.group(1)) if spread else 0,
                    "color": "#{:02X}{:02X}{:02X}".format(int(r), int(g), int(b)),
                    "alpha": num(a),
                }
            )
        out[name] = shadows
    return out


def font_family_name(dart_family):
    name = dart_family.removeprefix(FONT_PACKAGE_PREFIX)
    return re.sub(r"(?<=[a-z])(?=[A-Z])", " ", name)


def typography_tokens(text):
    sizes = doubles(class_body(text, "AppFontSizes"))
    line_heights = doubles(class_body(text, "AppLineHeights"))
    spacings = doubles(class_body(text, "AppLetterSpacing"))
    weights = {
        name: int(value)
        for name, value in re.findall(
            r"static const FontWeight (\w+) = FontWeight\.w(\d+);", class_body(text, "AppFontWeights")
        )
    }
    fonts = dict(re.findall(r"static const String (\w+) = '([^']*)';", class_body(text, "AppFonts")))
    for name, value in list(fonts.items()):
        if value in fonts:
            fonts[name] = fonts[value]

    body = class_body(text, "AppTypography")
    out = {}
    for name in sizes:
        match = re.search(r"static const TextStyle " + name + r" = TextStyle\((.*?)\n  \);", body, re.S)
        if not match:
            raise SystemExit(f"TextStyle {name} not found")
        style = match.group(1)
        family_key = re.search(r"fontFamily: AppFonts\.(\w+)", style).group(1)
        weight_key = re.search(r"fontWeight: AppFontWeights\.(\w+)", style).group(1)
        height = re.search(r"height: AppLineHeights\.(\w+) / AppFontSizes\.(\w+)", style)
        spacing_key = re.search(r"letterSpacing: AppLetterSpacing\.(\w+)", style).group(1)
        size = sizes[re.search(r"fontSize: AppFontSizes\.(\w+)", style).group(1)]
        line_height = line_heights[height.group(1)]
        ratio = line_height / sizes[height.group(2)]
        out["text/" + name] = {
            "dartFamily": fonts[family_key],
            "family": font_family_name(fonts[family_key]),
            "size": size,
            "weight": weights[weight_key],
            "lineHeightRatio": ratio,
            "lineHeightPx": num(round(ratio * size, 6)),
            "letterSpacing": spacings[spacing_key],
        }
    return out


def build_expected():
    colors = read_dart("colors/app_colors.dart")
    shadows = shadow_lists(read_dart("shadows/app_shadows.dart"))
    light = light_colors(colors)
    dark = dark_colors(colors)
    return {
        "color": {
            "light": {"color/" + k: v for k, v in light.items()},
            "dark": {"color/" + k: v for k, v in dark.items()},
        },
        "spacing": spacing_tokens(read_dart("spacing/app_spacing.dart")),
        "radius": radius_tokens(read_dart("shapes/app_shapes.dart")),
        "elevation": {
            "elevation/level" + k.removeprefix("elevation"): v
            for k, v in shadows.items()
            if re.fullmatch(r"elevation[1-5]", k)
        },
        "typography": typography_tokens(read_dart("typography/app_typography.dart")),
        "referenceOnly_darkElevation": {
            k: v for k, v in shadows.items() if re.fullmatch(r"darkElevation[1-3]", k)
        },
    }


def flatten(value, prefix=""):
    if isinstance(value, dict):
        out = {}
        for key, child in value.items():
            out.update(flatten(child, prefix + "/" + key if prefix else key))
        return out
    if isinstance(value, list):
        out = {}
        for index, child in enumerate(value):
            out.update(flatten(child, f"{prefix}[{index}]"))
        if not value:
            out[prefix + "[]"] = "empty"
        return out
    return {prefix: value}


def same(a, b):
    if isinstance(a, (int, float)) and isinstance(b, (int, float)) and not isinstance(a, bool):
        return abs(a - b) < 1e-9
    return a == b


def compare(expected, actual):
    mismatches = []
    for key in sorted(expected.keys() | actual.keys()):
        if key not in actual:
            mismatches.append(f"missing in tokens.json: {key} (dart: {expected[key]!r})")
        elif key not in expected:
            mismatches.append(f"not in dart: {key} (tokens.json: {actual[key]!r})")
        elif not same(expected[key], actual[key]):
            mismatches.append(f"{key}: dart {expected[key]!r} != tokens.json {actual[key]!r}")
    return mismatches


def main(argv):
    path = Path(argv[1]) if len(argv) > 1 else DEFAULT_TOKENS
    expected = flatten(build_expected())
    actual = flatten(json.loads(path.read_text()))
    mismatches = compare(expected, actual)
    for line in mismatches:
        print(line)
    print(f"mismatches: {len(mismatches)}")
    return 1 if mismatches else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
