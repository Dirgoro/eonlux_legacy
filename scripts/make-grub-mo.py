#!/usr/bin/env python3
"""Compila um catálogo .po simples em .mo (GNU gettext), sem msgfmt.

Uso: make-grub-mo.py entrada.po saida.mo

O parser cobre o subconjunto usado pelo Eonlux: entradas msgid/msgstr com
strings de uma ou mais linhas entre aspas, comentários (#) e cabeçalho.
"""

from __future__ import annotations

import struct
import sys
from pathlib import Path


def parse_po(text: str) -> dict[str, str]:
    entries: dict[str, str] = {}
    msgid: list[str] | None = None
    msgstr: list[str] | None = None
    current: list[str] | None = None

    def flush() -> None:
        nonlocal msgid, msgstr
        if msgid is not None and msgstr is not None:
            entries["".join(msgid)] = "".join(msgstr)
        msgid, msgstr = None, None

    for raw in text.splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("msgid "):
            if msgid is not None and msgstr is not None:
                flush()
            msgid = [unquote(line[6:])]
            current = msgid
        elif line.startswith("msgstr "):
            msgstr = [unquote(line[7:])]
            current = msgstr
        elif line.startswith('"') and current is not None:
            current.append(unquote(line))
        else:
            raise ValueError(f"linha .po não suportada: {raw!r}")
    flush()
    return entries


def unquote(value: str) -> str:
    value = value.strip()
    if not (value.startswith('"') and value.endswith('"')):
        raise ValueError(f"string .po inválida: {value!r}")
    body = value[1:-1]
    out: list[str] = []
    i = 0
    while i < len(body):
        ch = body[i]
        if ch == "\\" and i + 1 < len(body):
            nxt = body[i + 1]
            out.append({"n": "\n", "t": "\t", "r": "\r", '"': '"', "\\": "\\"}.get(nxt, nxt))
            i += 2
        else:
            out.append(ch)
            i += 1
    return "".join(out)


def build_mo(entries: dict[str, str]) -> bytes:
    if "" not in entries:
        entries[""] = ("Project-Id-Version: eonlux-boot 0.1.0~alpha1\n"
                       "MIME-Version: 1.0\n"
                       "Content-Type: text/plain; charset=UTF-8\n"
                       "Content-Transfer-Encoding: 8bit\n"
                       "Language: pt_BR\n"
                       "Plural-Forms: nplurals=2; plural=(n > 1);\n")
    keys = sorted(entries)
    n = len(keys)
    originals = [k.encode("utf-8") for k in keys]
    translations = [entries[k].encode("utf-8") for k in keys]

    header_size = 7 * 4
    orig_table = header_size
    trans_table = orig_table + n * 8
    data_start = trans_table + n * 8

    orig_blob = b"".join(s + b"\0" for s in originals)
    trans_blob = b"".join(s + b"\0" for s in translations)
    orig_offsets = []
    pos = data_start
    for s in originals:
        orig_offsets.append((len(s), pos))
        pos += len(s) + 1
    trans_offsets = []
    pos = data_start + len(orig_blob)
    for s in translations:
        trans_offsets.append((len(s), pos))
        pos += len(s) + 1

    out = bytearray()
    out += struct.pack("<7I", 0x950412DE, 0, n, orig_table, trans_table, 0, 0)
    for length, offset in orig_offsets:
        out += struct.pack("<2I", length, offset)
    for length, offset in trans_offsets:
        out += struct.pack("<2I", length, offset)
    out += orig_blob + trans_blob
    return bytes(out)


def main(argv: list[str]) -> int:
    if len(argv) != 3:
        print(__doc__)
        return 2
    src, dst = Path(argv[1]), Path(argv[2])
    entries = parse_po(src.read_text(encoding="utf-8"))
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_bytes(build_mo(entries))
    print(f"{dst} ({len(entries)} entradas)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
