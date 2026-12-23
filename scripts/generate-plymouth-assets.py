#!/usr/bin/env python3
"""Gera os assets do tema Plymouth (Loading 1) do Eonlux OS.

Entradas (originais preservados, nunca alterados):
  assets/incoming/Designer Visual/loading_1.png   (2688x1512, arte de fundo)
  assets/incoming/Designer Visual/logo.png        (800x800 RGBA, logo orbital)

Saidas (derivados reproduziveis, um conjunto por resolucao):
  assets/loading/loading-1/background-<W>x<H>.png  fundo adaptado (cover + crop central)
  assets/loading/loading-1/logo-<W>x<H>.png        logo no terco superior (tamanho por resolucao)
  assets/loading/loading-1/bar_track-<W>x<H>.png   trilho arredondado da barra de progresso
  assets/loading/loading-1/bar_fill-<W>x<H>.png    preenchimento (gradiente azul Eonlux), mesma caixa do trilho

As fracoes de layout abaixo espelham packages/eonlux-plymouth/.../eonlux.script:
  logo: centro em 0.235*H, diametro 0.17*H
  barra: centro em 0.575*H, largura 0.40*W, altura max(10 px, 0.02*H)
  status: centro em 0.665*H (desenhado pelo Plymouth com Image.Text)

A arte e clara (branco/azul), entao barra e texto usam azul-marinho/azul
Eonlux para contraste. O logo e o simbolo oficial (sem redesenho).
"""

from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image, ImageDraw

# Resolucoes com conjunto nativo (o script escolhe pelo tamanho da tela e
# escala o conjunto mais proximo quando a resolucao nao esta nesta lista).
RESOLUTIONS = [
    (1024, 600),
    (1280, 720),
    (1280, 800),
    (1366, 768),
    (1600, 900),
    (1680, 1050),
    (1920, 1080),
    (1920, 1200),
]

# ------------------------------------------------------------------ layout
# Logo 1,5x maior que o padrao inicial (decisao do responsavel em 21/12/2026):
# diametro 0.255*H com centro em 0.21*H (mantem o logo no terco superior).
LOGO_CENTER_Y = 0.21
LOGO_SIZE = 0.255
BAR_CENTER_Y = 0.575
BAR_WIDTH = 0.40
BAR_HEIGHT = 0.02
STATUS_CENTER_Y = 0.665

# ------------------------------------------------------------------ paleta
# Azul-marinho e azuis do logo Eonlux (docs/05-identidade-visual-e-assets.md)
NAVY = (11, 31, 58)          # #0B1F3A - borda externa do trilho
BLUE_DARK = (10, 61, 145)    # #0A3D91
BLUE = (21, 101, 192)        # #1565C0
BLUE_LIGHT = (30, 136, 229)  # #1E88E5
CYAN = (79, 195, 247)        # #4FC3F7
TRACK_FILL = (255, 255, 255)

SS = 4  # supersampling para cantos arredondados suaves


def layout(w: int, h: int) -> dict[str, int]:
    """Geometria em pixels para uma resolucao (mesmas formulas do script)."""
    bar_h = max(10, int(h * BAR_HEIGHT + 0.5))
    return {
        "logo_px": int(h * LOGO_SIZE + 0.5),
        "bar_w": int(w * BAR_WIDTH + 0.5),
        "bar_h": bar_h,
        "bar_border": max(2, int(round(bar_h * 0.12))),
    }


def cover_resize(img: Image.Image, w: int, h: int) -> Image.Image:
    """Redimensiona cobrindo WxH e recorta o centro (sem distorcer a arte)."""
    sw, sh = img.size
    scale = max(w / sw, h / sh)
    nw, nh = int(round(sw * scale)), int(round(sh * scale))
    resized = img.resize((nw, nh), Image.LANCZOS)
    left = (nw - w) // 2
    top = (nh - h) // 2
    return resized.crop((left, top, left + w, top + h))


def make_background(src: Image.Image, w: int, h: int) -> Image.Image:
    return cover_resize(src.convert("RGB"), w, h)


def make_logo(src: Image.Image, px: int) -> Image.Image:
    return src.convert("RGBA").resize((px, px), Image.LANCZOS)


def make_track(w: int, h: int, border: int) -> Image.Image:
    """Trilho arredondado: borda azul-marinho + interior branco translucido."""
    W, H = w * SS, h * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    radius = H // 2
    b = border * SS
    # borda
    d.rounded_rectangle((0, 0, W - 1, H - 1), radius=radius, fill=NAVY + (240,))
    # interior claro (deixa a arte aparecer de leve, sem perder contraste)
    inner_r = max(1, radius - b)
    d.rounded_rectangle((b, b, W - 1 - b, H - 1 - b), radius=inner_r, fill=TRACK_FILL + (205,))
    # brilho superior discreto
    top_h = max(1, int(H * 0.22))
    hi = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    hd = ImageDraw.Draw(hi)
    hd.rounded_rectangle((b, b, W - 1 - b, b + top_h), radius=inner_r, fill=(255, 255, 255, 70))
    img = Image.alpha_composite(img, hi)
    return img.resize((w, h), Image.LANCZOS)


def make_fill(w: int, h: int, border: int) -> Image.Image:
    """Preenchimento da barra: gradiente horizontal azul Eonlux com cantos suaves."""
    W, H = w * SS, h * SS
    stops = [(0.0, BLUE_DARK), (0.35, BLUE), (0.70, BLUE_LIGHT), (1.0, CYAN)]
    grad = Image.new("RGBA", (W, H))
    px = grad.load()
    for x in range(W):
        t = x / max(1, W - 1)
        for i in range(len(stops) - 1):
            t0, c0 = stops[i]
            t1, c1 = stops[i + 1]
            if t <= t1 or i == len(stops) - 2:
                f = 0.0 if t1 == t0 else min(1.0, max(0.0, (t - t0) / (t1 - t0)))
                c = tuple(int(round(c0[k] + (c1[k] - c0[k]) * f)) for k in range(3))
                break
        for y in range(H):
            px[x, y] = c + (255,)

    # brilho superior (dá volume à barra)
    sheen = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sp = sheen.load()
    for y in range(H):
        f = y / max(1, H - 1)
        a = int(round(52 * max(0.0, 1.0 - f * 1.8)))
        if a > 0:
            for x in range(W):
                sp[x, y] = (255, 255, 255, a)
    grad = Image.alpha_composite(grad, sheen)

    # mascara interna (mesmo afastamento da borda do trilho + 1 px de respiro)
    pad = border + max(1, int(round(h * 0.06)))
    p = pad * SS
    mask = Image.new("L", (W, H), 0)
    md = ImageDraw.Draw(mask)
    radius = max(1, H // 2 - p)
    md.rounded_rectangle((p, p, W - 1 - p, H - 1 - p), radius=radius, fill=255)
    grad.putalpha(mask)
    return grad.resize((w, h), Image.LANCZOS)


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--assets-dir", required=True, help="pasta com loading_1.png e logo.png")
    ap.add_argument("--out-dir", required=True, help="pasta de saida (assets/loading/loading-1)")
    ap.add_argument("--only", default="", help="gera apenas uma resolucao (ex.: 1024x600)")
    args = ap.parse_args()

    src_dir = Path(args.assets_dir)
    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    art = Image.open(src_dir / "loading_1.png")
    logo_src = Image.open(src_dir / "logo.png")

    wanted = set(args.only.split(",")) if args.only else None
    for w, h in RESOLUTIONS:
        name = f"{w}x{h}"
        if wanted and name not in wanted:
            continue
        geo = layout(w, h)
        bg = make_background(art, w, h)
        bg.save(out_dir / f"background-{name}.png", optimize=True)
        logo = make_logo(logo_src, geo["logo_px"])
        logo.save(out_dir / f"logo-{name}.png", optimize=True)
        track = make_track(geo["bar_w"], geo["bar_h"], geo["bar_border"])
        track.save(out_dir / f"bar_track-{name}.png", optimize=True)
        fill = make_fill(geo["bar_w"], geo["bar_h"], geo["bar_border"])
        fill.save(out_dir / f"bar_fill-{name}.png", optimize=True)
        print(f"{name}: logo={geo['logo_px']}px barra={geo['bar_w']}x{geo['bar_h']}px")


if __name__ == "__main__":
    main()
