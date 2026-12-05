"""Genera el icono, el splash y los assets de marca de la app.

Uso (desde la raiz del repositorio):
    backend/.venv/bin/python frontend/tool/generate_brand_assets.py

Es reproducible: no depende de archivos externos. El master vive en
`frontend/assets/branding/app_icon.png` y desde ahi se derivan Android, iOS y
web. La marca es un cerebro con linea de pulso, en la paleta azul/teal de la app.
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

FRONTEND = Path(__file__).resolve().parents[1]
BRANDING = FRONTEND / "assets" / "branding"
ANDROID_RES = FRONTEND / "android" / "app" / "src" / "main" / "res"
WEB = FRONTEND / "web"
IOS_ICONS = (
    FRONTEND / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
)

S = 1024
NAVY_TOP = (8, 45, 82)
NAVY_BOTTOM = (17, 92, 148)
WHITE = (247, 251, 254, 255)
INK = (11, 58, 102, 255)
TEAL = (38, 230, 198, 255)


def _cubic(p0, p1, p2, p3, n: int = 32):
    points = []
    for i in range(n + 1):
        t = i / n
        points.append(
            (
                int(
                    (1 - t) ** 3 * p0[0]
                    + 3 * (1 - t) ** 2 * t * p1[0]
                    + 3 * (1 - t) * t * t * p2[0]
                    + t**3 * p3[0]
                ),
                int(
                    (1 - t) ** 3 * p0[1]
                    + 3 * (1 - t) ** 2 * t * p1[1]
                    + 3 * (1 - t) * t * t * p2[1]
                    + t**3 * p3[1]
                ),
            )
        )
    return points


def _draw_mark(image: Image.Image, *, scale: float = 1.0, dx: int = 0, dy: int = 0):
    """Dibuja cerebro + pulso sobre una imagen RGBA ya existente."""
    draw = ImageDraw.Draw(image)
    if scale != 1.0:
        # Render a 1024 canvas and resize for perfect downscaling.
        canvas = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        _draw_mark(canvas, scale=1.0)
        resized = canvas.resize(
            (int(S * scale), int(S * scale)), Image.LANCZOS
        )
        image.alpha_composite(resized, (dx, dy))
        return

    left_top = [
        _cubic((512, 300), (470, 286), (416, 284), (370, 306)),
        _cubic((370, 306), (320, 326), (286, 368), (276, 424)),
        _cubic((276, 424), (264, 486), (274, 552), (300, 602)),
        _cubic((300, 602), (326, 652), (372, 680), (424, 684)),
        _cubic((424, 684), (462, 687), (492, 674), (508, 648)),
    ]
    right_bottom = [
        _cubic((516, 648), (532, 674), (562, 687), (600, 684)),
        _cubic((600, 684), (652, 680), (698, 652), (724, 602)),
        _cubic((724, 602), (750, 552), (760, 486), (748, 424)),
        _cubic((748, 424), (738, 368), (704, 326), (654, 306)),
        _cubic((654, 306), (608, 284), (554, 286), (512, 300)),
    ]
    outline = []
    for segment in left_top + right_bottom:
        outline.extend(segment)

    brain = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    brain_draw = ImageDraw.Draw(brain)
    brain_draw.polygon(outline, fill=WHITE)

    fissure = _cubic((512, 316), (506, 380), (518, 470), (512, 560))
    brain_draw.line(fissure, fill=INK, width=24, joint="curve")
    brain_draw.ellipse([500, 304, 524, 328], fill=INK)
    brain_draw.ellipse([500, 548, 524, 572], fill=INK)

    folds = [
        [(368, 404), (340, 452), (366, 492), (340, 536)],
        [(424, 372), (402, 420), (430, 458), (408, 500)],
        [(468, 348), (454, 390), (472, 424), (458, 458)],
        [(556, 348), (570, 390), (552, 424), (566, 458)],
        [(600, 372), (622, 420), (594, 458), (616, 500)],
        [(656, 404), (684, 452), (658, 492), (684, 536)],
    ]
    for fold in folds:
        brain_draw.line(fold, fill=INK, width=20, joint="curve")
        for point in (fold[0], fold[-1]):
            brain_draw.ellipse(
                [point[0] - 10, point[1] - 10, point[0] + 10, point[1] + 10],
                fill=INK,
            )

    lower_folds = [
        [(360, 588), (392, 620), (424, 626), (456, 608)],
        [(568, 608), (600, 626), (632, 620), (664, 588)],
    ]
    for fold in lower_folds:
        brain_draw.line(fold, fill=INK, width=16, joint="curve")
        for point in (fold[0], fold[-1]):
            brain_draw.ellipse(
                [point[0] - 8, point[1] - 8, point[0] + 8, point[1] + 8],
                fill=INK,
            )

    image.alpha_composite(brain)

    pulse = [
        (168, 796),
        (322, 796),
        (372, 796),
        (404, 754),
        (442, 842),
        (480, 796),
        (616, 796),
        (656, 796),
        (686, 768),
        (714, 826),
        (746, 796),
        (856, 796),
    ]
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    glow_draw = ImageDraw.Draw(glow)
    glow_draw.line(pulse, fill=(38, 230, 198, 85), width=30, joint="curve")
    image.alpha_composite(glow.filter(ImageFilter.GaussianBlur(14)))

    line_layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    line_draw = ImageDraw.Draw(line_layer)
    line_draw.line(pulse, fill=TEAL, width=15, joint="curve")
    for point in ((404, 754), (442, 842)):
        line_draw.ellipse(
            [point[0] - 8, point[1] - 8, point[0] + 8, point[1] + 8],
            fill=TEAL,
        )
    image.alpha_composite(line_layer)


def _background(size: int = S) -> Image.Image:
    image = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    for y in range(size):
        t = y / (size - 1)
        color = tuple(
            int(NAVY_TOP[i] * (1 - t) + NAVY_BOTTOM[i] * t) for i in range(3)
        ) + (255,)
        draw.line([(0, y), (size, y)], fill=color)

    ring = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    ring_draw = ImageDraw.Draw(ring)
    margin = int(size * 0.105)
    ring_draw.ellipse(
        [margin, margin, size - margin, size - margin],
        outline=(38, 230, 198, 26),
        width=max(2, size // 340),
    )
    image.alpha_composite(ring.filter(ImageFilter.GaussianBlur(size / 512)))
    return image


def _icon(size: int) -> Image.Image:
    canvas = _background(size)
    mark = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    _draw_mark(mark)
    canvas.alpha_composite(mark.resize((size, size), Image.LANCZOS))
    return canvas


def _mark(size: int, padding: float = 0.0) -> Image.Image:
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    inner = int(size * (1 - padding * 2))
    mark = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    _draw_mark(mark)
    canvas.alpha_composite(
        mark.resize((inner, inner), Image.LANCZOS),
        (int(size * padding), int(size * padding)),
    )
    return canvas


def _save(image: Image.Image, path: Path, *, rgb: bool = False):
    path.parent.mkdir(parents=True, exist_ok=True)
    output = image.convert("RGB") if rgb else image
    output.save(path, "PNG", optimize=True)


def main() -> None:
    BRANDING.mkdir(parents=True, exist_ok=True)

    master = _icon(S)
    _save(master, BRANDING / "app_icon.png")
    _save(_mark(S), BRANDING / "app_mark.png")

    android_sizes = {
        "mdpi": 48,
        "hdpi": 72,
        "xhdpi": 96,
        "xxhdpi": 144,
        "xxxhdpi": 192,
    }
    for density, size in android_sizes.items():
        icon = _icon(size)
        _save(icon, ANDROID_RES / f"mipmap-{density}" / "ic_launcher.png")
        _save(icon, ANDROID_RES / f"mipmap-{density}" / "ic_launcher_round.png")
    _save(_mark(512), ANDROID_RES / "drawable-nodpi" / "launch_logo.png")

    _save(_icon(64), WEB / "favicon.png")
    _save(_icon(192), WEB / "icons" / "Icon-192.png")
    _save(_icon(512), WEB / "icons" / "Icon-512.png")
    _save(_icon(192), WEB / "icons" / "Icon-maskable-192.png")
    _save(_icon(512), WEB / "icons" / "Icon-maskable-512.png")

    ios_sizes = {
        "Icon-App-20x20@1x.png": 20,
        "Icon-App-20x20@2x.png": 40,
        "Icon-App-20x20@3x.png": 60,
        "Icon-App-29x29@1x.png": 29,
        "Icon-App-29x29@2x.png": 58,
        "Icon-App-29x29@3x.png": 87,
        "Icon-App-40x40@1x.png": 40,
        "Icon-App-40x40@2x.png": 80,
        "Icon-App-40x40@3x.png": 120,
        "Icon-App-60x60@2x.png": 120,
        "Icon-App-60x60@3x.png": 180,
        "Icon-App-76x76@1x.png": 76,
        "Icon-App-76x76@2x.png": 152,
        "Icon-App-83.5x83.5@2x.png": 167,
        "Icon-App-1024x1024@1x.png": 1024,
    }
    for filename, size in ios_sizes.items():
        _save(_icon(size), IOS_ICONS / filename, rgb=True)

    print(f"Master: {BRANDING / 'app_icon.png'}")
    print(f"Android: {len(android_sizes) * 2} iconos + splash")
    print(f"Web/iOS: iconos actualizados")


if __name__ == "__main__":
    main()
