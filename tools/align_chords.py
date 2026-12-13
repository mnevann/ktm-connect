"""Re-align chords using exact x positions from the Buku Camping PDFs.

Usage: python align_chords.py <catalog.json> <out.json> <pdf1> [<pdf2> ...]

For every chord row in the PDFs, find the lyric row right below it and place each
chord at the lyric character whose x position matches. The result is written as
ChordPro-style inline chords ("[G]Ada satu so[Am]batku") into a new field
`chordpro` on each version of the catalog. Lines that cannot be matched fall back
to the column positions in the existing text.
"""
import json
import re
import sys

import pymupdf

CHORD = re.compile(
    r"^\(?([A-G])(#|b|es|is|s)?((?:maj|min|dim|aug|sus|add|m|M|\+|-|°|\d)*)"
    r"(?:/([A-G])(#|b|es|is)?)?\)?[.,]*$"
)
LABEL = re.compile(r"^(reff|intro|int|coda|ending|chorus|bridge|interlude)\s*:?$", re.I)
SKIP = {":", "|", "-", "–", "x2", "2x", "(2x)"}


def is_chord(tok):
    return bool(CHORD.match(tok))


def is_chord_tokens(toks):
    toks = [t for t in toks if t and t not in SKIP and not LABEL.match(t)]
    if not toks:
        return False
    return sum(is_chord(t) for t in toks) / len(toks) >= 0.7


def norm(s):
    s = s.replace("�", "").replace("’", "").replace("'", "").lower()
    return re.sub(r"[^a-z0-9]", "", s)


def fix(s):
    return s.replace("�", "’")


def page_rows(page):
    """Return rows: list of (y, [chars]) where chars = (x0, x1, c)."""
    chars = []
    raw = page.get_text("rawdict")
    for b in raw["blocks"]:
        for ln in b.get("lines", []):
            for sp in ln["spans"]:
                for ch in sp["chars"]:
                    x0, y0, x1, y1 = ch["bbox"]
                    chars.append(((y0 + y1) / 2, x0, x1, ch["c"]))
    chars.sort()
    rows = []
    for yc, x0, x1, c in chars:
        if rows and abs(rows[-1][0] - yc) < 3.5:
            rows[-1][1].append((x0, x1, c))
        else:
            rows.append([yc, [(x0, x1, c)]])
    out = []
    for yc, cs in rows:
        cs.sort()
        out.append((yc, cs))
    return out


def row_text(cs):
    """Rebuild text with spaces from gaps; return (text, char x0 list aligned to text)."""
    text, xs = [], []
    prev_x1 = None
    for x0, x1, c in cs:
        if c == " ":
            if text and text[-1] != " ":
                text.append(" ")
                xs.append(x0)
            prev_x1 = x1
            continue
        if prev_x1 is not None and x0 - prev_x1 > 1.6 and text and text[-1] != " ":
            text.append(" ")
            xs.append(prev_x1)
        text.append(c)
        xs.append(x0)
        prev_x1 = x1
    return "".join(text), xs


def row_words(cs):
    text, xs = row_text(cs)
    words = []
    for m in re.finditer(r"\S+", text):
        words.append((m.group(0), xs[m.start()]))
    return text, xs, words


VOWELS = set("aiueoAIUEO")


def snap(text, idx):
    """Move a chord to a natural spot: a word start, or the start of a syllable."""
    if idx >= len(text):
        return idx
    # skip forward off a space
    while idx < len(text) and text[idx] == " ":
        idx += 1
    if idx >= len(text):
        return idx
    start = idx
    while start > 0 and text[start - 1] != " ":
        start -= 1
    if idx - start <= 1:
        return start
    # Indonesian syllables start with a consonant before a vowel: hatik|u -> hati|ku
    if text[idx] in VOWELS and text[idx - 1].isalpha() and text[idx - 1] not in VOWELS:
        idx -= 1
    return idx


def to_chordpro(chords, lyric, xs):
    """chords: [(name, x)], lyric text with per-char x0 list."""
    inserts = []  # (index, chord)
    for name, cx in chords:
        if not xs or cx > xs[-1] + 6:
            idx = len(lyric)
        else:
            # last character that starts at or before the chord's left edge
            idx = 0
            for i, x in enumerate(xs):
                if x <= cx + 1.0:
                    idx = i
                else:
                    break
            idx = snap(lyric, idx)
        inserts.append((idx, name))
    out = lyric
    tail = []
    for idx, name in sorted(inserts, key=lambda t: t[0], reverse=True):
        if idx >= len(lyric):
            tail.insert(0, name)
        else:
            out = out[:idx] + f"[{name}]" + out[idx:]
    if tail:
        out = out.rstrip() + " " + "".join(f"[{t}]" for t in tail)
    return fix(out).strip()


def build_map(pdf_paths):
    table = {}
    for path in pdf_paths:
        doc = pymupdf.open(path)
        for page in doc:
            rows = [(y,) + row_words(cs) for y, cs in page_rows(page)]
            for i, (y, text, xs, words) in enumerate(rows):
                toks = [w for w, _ in words]
                if not is_chord_tokens(toks) or i + 1 >= len(rows):
                    continue
                ny, ntext, nxs, nwords = rows[i + 1]
                if ny - y > 20 or is_chord_tokens([w for w, _ in nwords]):
                    continue
                chords = [(w.strip("()"), x) for w, x in words if is_chord(w)]
                key = norm(ntext) + "|" + " ".join(c for c, _ in chords)
                table.setdefault(key, to_chordpro(chords, ntext, nxs))
    return table


def fallback(chord_line, lyric):
    """Use column positions from the existing text."""
    chords = [(m.group(0).strip("()"), m.start() - 1.0) for m in re.finditer(r"\S+", chord_line)
              if is_chord(m.group(0))]
    return to_chordpro(chords, lyric, list(range(len(lyric))))


def convert(text, table, stats):
    lines = text.split("\n")
    out = []
    i = 0
    while i < len(lines):
        line = lines[i]
        toks = line.split()
        if is_chord_tokens(toks):
            nxt = lines[i + 1] if i + 1 < len(lines) else None
            if nxt is not None and nxt.strip() and not is_chord_tokens(nxt.split()):
                chords = [t.strip("()") for t in toks if is_chord(t)]
                key = norm(nxt) + "|" + " ".join(chords)
                if key in table:
                    out.append(table[key])
                    stats["matched"] += 1
                else:
                    out.append(fallback(line, nxt.rstrip()))
                    stats["fallback"] += 1
                i += 2
                continue
            # chord-only line (intro etc.)
            out.append(" ".join(f"[{t.strip('()')}]" if is_chord(t) else t for t in toks))
            i += 1
            continue
        out.append(line.strip())
        i += 1
    return "\n".join(out)


def main():
    catalog_path, out_path, *pdfs = sys.argv[1:]
    table = build_map(pdfs)
    with open(catalog_path, encoding="utf-8") as f:
        cat = json.load(f)
    stats = {"matched": 0, "fallback": 0}
    for song in cat["songs"]:
        for v in song["versions"]:
            v["chordpro"] = convert(v["text"], table, stats)
    cat.setdefault("format_notes", []).append(
        "chordpro = teks lagu dengan chord inline [G], posisinya disejajarkan ulang dari koordinat PDF asli."
    )
    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(cat, f, ensure_ascii=False, indent=2)
    print("pdf pairs:", len(table), "| lines matched:", stats["matched"], "| fallback:", stats["fallback"])


if __name__ == "__main__":
    main()
