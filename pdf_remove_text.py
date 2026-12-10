#!/usr/bin/env python3
"""Remove text from a PDF, leaving everything else as it was.

    pdf-remove-text input.pdf "text to remove" [more text ...] [-o output.pdf] [-i] [--dry-run]

The text is deleted from the page content (not covered with a box), so it can't be
selected, copied or recovered. Images and drawings are left untouched. Lines don't
reflow: the space where the text was stays empty.

A phrase that wraps onto the next line is found too: it is matched as a run of whole
words, so line breaks and extra spaces in the PDF don't matter. In that case the first
and last words must be whole words (not part of a word).
"""
import argparse
import os
import sys

import pymupdf


def word_runs(page, text, ignore_case):
    """Find `text` as a run of whole words in reading order, across line breaks.
    Returns one rectangle per matched word."""
    norm = (lambda s: s.lower()) if ignore_case else (lambda s: s)
    want = [norm(w) for w in text.split()]
    words = page.get_text("words", sort=True)  # (x0, y0, x1, y1, word, block, line, n)
    have = [norm(w[4]) for w in words]
    rects, i = [], 0
    while i <= len(have) - len(want):
        if have[i:i + len(want)] == want:
            rects += [pymupdf.Rect(w[:4]) for w in words[i:i + len(want)]]
            i += len(want)
        else:
            i += 1
    return rects


def main() -> int:
    p = argparse.ArgumentParser(description="Remove text from a PDF without changing anything else.")
    p.add_argument("input")
    p.add_argument("text", nargs="+", help="text to remove (each argument separately)")
    p.add_argument("-o", "--output", help="default: <input>-cleaned.pdf")
    p.add_argument("-i", "--ignore-case", action="store_true", help="also match different capitalisation")
    p.add_argument("--dry-run", action="store_true", help="only report where the text is found")
    a = p.parse_args()

    out = a.output or os.path.splitext(a.input)[0] + "-cleaned.pdf"
    if not os.path.isfile(a.input):
        print(f"no such file: {a.input}", file=sys.stderr)
        return 1
    try:
        doc = pymupdf.open(a.input)
    except Exception as e:
        print(f"can't open {a.input} as a PDF: {e}", file=sys.stderr)
        return 1
    flags = 0 if a.ignore_case else pymupdf.TEXT_PRESERVE_WHITESPACE
    total = 0
    for page in doc:
        found = 0
        for t in a.text:
            hits = page.search_for(t, flags=flags)
            if not a.ignore_case:  # search_for is case-insensitive; keep only exact matches
                hits = [r for r in hits if t in page.get_textbox(r + (-1, -1, 1, 1))]
            n = len(hits)
            if not hits and len(t.split()) > 1:
                hits = word_runs(page, t, a.ignore_case)  # the phrase wraps across lines
                n = len(hits) // len(t.split())
            for r in hits:
                page.add_redact_annot(r, fill=False)  # no box: leave the area as the page background
            found += n
            if hits:
                print(f"page {page.number + 1}: {n} x {t!r}")
        if found and not a.dry_run:
            page.apply_redactions(images=pymupdf.PDF_REDACT_IMAGE_NONE,
                                  graphics=pymupdf.PDF_REDACT_LINE_ART_NONE)
        total += found

    if total == 0:
        print("not found; nothing written", file=sys.stderr)
        return 1
    if a.dry_run:
        print(f"{total} match(es); --dry-run, nothing written")
        return 0
    try:
        doc.save(out, garbage=3, deflate=True)
    except Exception as e:
        print(f"can't write {out}: {e}", file=sys.stderr)
        print("If that file is open in a PDF viewer (Windows locks open files), close it and run again,",
              file=sys.stderr)
        print("or write to another file with -o.", file=sys.stderr)
        return 1
    print(f"removed {total} match(es) -> {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
