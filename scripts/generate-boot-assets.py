#!/usr/bin/env python3
"""Gera os assets de runtime do tema GRUB2 do Eonlux OS.

Entradas (originais preservados, nunca alterados):
  assets/incoming/Designer Visual/background_bootloader.png
  assets/incoming/Designer Visual/logo.png

Saídas (derivados reproduzíveis):
  assets/bootloader/background.png      # fundo mestre 1920x1080 (16:9) com logo
  assets/bootloader/theme/frame_*.png   # moldura nine-patch (borda, cabeçalho, divisor)
  assets/bootloader/theme/select_*.png  # barra do item selecionado (branca)

A moldura é redesenhada a partir de menu_frame_bootloader.png: geometria
(cantos, borda de 3 px, faixa de cabeçalho, divisor) e paleta foram medidas no
mockup Bootloader.jpg e na moldura original. O desenho é feito em supersampling
e reduzido com LANCZOS para manter bordas suaves no GRUB, que não escala slices.
"""

from __future__ import annotations

import argparse
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageOps

# ---------------------------------------------------------------- paleta medida
# Borda ciano/azul do mockup (~#3476DA), interior azul-marinho translúcido
# (A≈220, como a moldura original A≈223), cabeçalho um pouco mais claro.
BORDER = (63, 130, 224, 255)
INTERIOR = (12, 25, 52, 220)
HEADER_TOP = (22, 47, 96, 226)
HEADER_BOTTOM = (13, 29, 62, 222)
DIVIDER = (66, 136, 232, 238)
BODY_GLOW = (26, 58, 118, 220)

# --------------------------------------------------------------- geometria fixa
# Em px reais do GRUB (sem escala): a moldura nine-patch usa estes tamanhos.
PAD_X = 12          # largura de W/E/NW/NE/SW/SE (pad esquerdo/direito)
PAD_TOP = 64        # altura de N/NW/NE (cabeçalho + divisor + respiro)
PAD_BOTTOM = 12     # altura de S/SW/SE (borda inferior + respiro)
RADIUS = 10
BORDER_W = 3
DIVIDER_ROW = 54    # primeira linha do divisor (3 px: 54..56)

FRAME_W = 900       # referência de desenho; só as fatias importam
FRAME_H = 560
SS = 4              # supersampling

MASTER_SIZE = (1920, 1080)
LOGO_WIDTH_FRAC = 0.165
LOGO_TOP_FRAC = 0.085


def _rounded_mask(size: tuple[int, int], radius: int, box: tuple[int, int, int, int] | None = None) -> Image.Image:
    mask = Image.new("L", size, 0)
    d = ImageDraw.Draw(mask)
    d.rounded_rectangle(box or (0, 0, size[0] - 1, size[1] - 1), radius=radius, fill=255)
    return mask


def _vertical_gradient(size: tuple[int, int], top: tuple[int, int, int, int],
                       bottom: tuple[int, int, int, int]) -> Image.Image:
    w, h = size
    im = Image.new("RGBA", (1, h))
    px = im.load()
    for y in range(h):
        t = y / max(1, h - 1)
        px[0, y] = tuple(round(top[i] + (bottom[i] - top[i]) * t) for i in range(4))
    return im.resize((w, h), Image.NEAREST)


def build_frame_slices(out_dir: Path) -> None:
    out_dir.mkdir(parents=True, exist_ok=True)
    w, h = FRAME_W * SS, FRAME_H * SS
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    # interior translúcido + borda arredondada
    d.rounded_rectangle([0, 0, w - 1, h - 1], radius=RADIUS * SS, fill=INTERIOR)
    inner_box = (BORDER_W * SS, BORDER_W * SS,
                 (FRAME_W - BORDER_W) * SS - 1, (FRAME_H - BORDER_W) * SS - 1)
    inner_mask = _rounded_mask((w, h), (RADIUS - BORDER_W) * SS, inner_box)

    # cabeçalho: gradiente vertical até o divisor
    band_h = DIVIDER_ROW * SS
    grad = _vertical_gradient((w, band_h), HEADER_TOP, HEADER_BOTTOM)
    im.paste(grad, (0, 0), inner_mask.crop((0, 0, w, band_h)))

    # divisor de 3 px (54..56), atravessa toda a largura interna
    band = Image.new("RGBA", (w, 3 * SS), DIVIDER)
    im.paste(band, (0, DIVIDER_ROW * SS),
             inner_mask.crop((0, DIVIDER_ROW * SS, w, (DIVIDER_ROW + 3) * SS)))

    # borda por cima de tudo
    d.rounded_rectangle([0, 0, w - 1, h - 1], radius=RADIUS * SS,
                        outline=BORDER, width=BORDER_W * SS)

    # corpo central com brilho azul sutil, sem tocar as bordas (evita emenda)
    cw = 64
    c4 = cw * SS
    c = Image.new("RGBA", (c4, c4), INTERIOR)
    cp = c.load()
    for y in range(c4):
        for x in range(c4):
            dx = (x - (c4 - 1) / 2) / (c4 / 2)
            dy = (y - (c4 - 1) / 2) / (c4 / 2)
            dist = min(1.0, math.sqrt(dx * dx + dy * dy))
            t = max(0.0, 1.0 - dist)
            t = t * t * (3 - 2 * t)
            # limita o brilho a 60% para o centro não virar mancha
            t *= 0.60
            cp[x, y] = tuple(round(INTERIOR[i] + (BODY_GLOW[i] - INTERIOR[i]) * t) for i in range(4))
    c.resize((cw, cw), Image.LANCZOS).save(out_dir / "frame_c.png", optimize=True)

    def crop_slice(x: int, y: int, sw: int, sh: int, name: str) -> None:
        piece = im.crop((x * SS, y * SS, (x + sw) * SS, (y + sh) * SS))
        piece.resize((sw, sh), Image.LANCZOS).save(out_dir / name, optimize=True)

    crop_slice(0, 0, PAD_X, PAD_TOP, "frame_nw.png")
    crop_slice(100, 0, 16, PAD_TOP, "frame_n.png")
    crop_slice(FRAME_W - PAD_X, 0, PAD_X, PAD_TOP, "frame_ne.png")
    crop_slice(0, 150, PAD_X, 48, "frame_w.png")
    crop_slice(FRAME_W - PAD_X, 150, PAD_X, 48, "frame_e.png")
    crop_slice(0, FRAME_H - PAD_BOTTOM, PAD_X, PAD_BOTTOM, "frame_sw.png")
    crop_slice(100, FRAME_H - PAD_BOTTOM, 16, PAD_BOTTOM, "frame_s.png")
    crop_slice(FRAME_W - PAD_X, FRAME_H - PAD_BOTTOM, PAD_X, PAD_BOTTOM, "frame_se.png")

    # barra selecionada: branco puro, W/E 12 px (pad do texto), C 1x1 esticado
    Image.new("RGBA", (12, 1), (255, 255, 255, 255)).save(out_dir / "select_w.png", optimize=True)
    Image.new("RGBA", (1, 1), (255, 255, 255, 255)).save(out_dir / "select_c.png", optimize=True)
    Image.new("RGBA", (12, 1), (255, 255, 255, 255)).save(out_dir / "select_e.png", optimize=True)


def build_background(assets_dir: Path, out_dir: Path) -> None:
    out_dir.mkdir(parents=True, exist_ok=True)
    bg = Image.open(assets_dir / "background_bootloader.png").convert("RGB")
    # 4:3 -> 16:9 por recorte central (o miolo da arte é abstrato; nada de texto)
    canvas = ImageOps.fit(bg, MASTER_SIZE, method=Image.LANCZOS, centering=(0.5, 0.5)).convert("RGBA")

    logo = Image.open(assets_dir / "logo.png").convert("RGBA")
    logo = logo.crop(logo.getbbox())
    logo_w = round(MASTER_SIZE[0] * LOGO_WIDTH_FRAC)
    logo_h = round(logo.height * logo_w / logo.width)
    logo = logo.resize((logo_w, logo_h), Image.LANCZOS)
    x = (MASTER_SIZE[0] - logo_w) // 2
    y = round(MASTER_SIZE[1] * LOGO_TOP_FRAC)
    canvas.alpha_composite(logo, (x, y))
    canvas.convert("RGB").save(out_dir / "background.png", optimize=True)


def main() -> int:
    script = Path(__file__).resolve()
    root = script.parents[2] if len(script.parents) > 2 else Path.cwd()
    ap = argparse.ArgumentParser(description="Gera fundo e slices do tema GRUB do Eonlux")
    ap.add_argument("--assets-dir", type=Path,
                    default=root / "assets" / "incoming" / "Designer Visual")
    ap.add_argument("--out-dir", type=Path, default=root / "assets" / "bootloader")
    args = ap.parse_args()

    build_background(args.assets_dir, args.out_dir)
    build_frame_slices(args.out_dir / "theme")
    print(f"background: {args.out_dir / 'background.png'}")
    print(f"slices:     {args.out_dir / 'theme'}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
