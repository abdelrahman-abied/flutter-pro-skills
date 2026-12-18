#!/usr/bin/env python3
"""Regenerate skills/dart-flutter-best-practices/references/effective-dart.md.

Inputs (all treated as data):
  --site     dart-lang/site-www checkout (reads src/content/effective-dart/*.md,
             src/data/linter_rules.json)
  --lints    dart-lang/core checkout (reads pkgs/lints/lib/{core,recommended}.yaml)
  --flutter  flutter/packages checkout (reads packages/flutter_lints/lib/flutter.yaml)
  --overlay  the current effective-dart.md; hand-written content (Note column and
             lints the source page doesn't mention) is carried over by heading.
  --out      output path (default stdout)
  --report   print a JSON report of overlay usage and unknown lints to stderr

Rows (headings, order, source lint mentions, lint sets) come from upstream.
Notes and extra lint mappings come from the overlay, keyed by verbatim heading:
edit a Note in effective-dart.md, then regenerate to check it round-trips.

Usage (python3 stdlib only; fetch the three sources first, e.g. shallow clones):
  git clone --depth 1 https://github.com/dart-lang/site-www  /tmp/ed/site-www
  git clone --depth 1 https://github.com/dart-lang/core      /tmp/ed/core
  git clone --depth 1 --filter=blob:none --sparse https://github.com/flutter/packages /tmp/ed/fpk
  git -C /tmp/ed/fpk sparse-checkout set packages/flutter_lints
  F=skills/dart-flutter-best-practices/references/effective-dart.md
  python3 -I tools/gen_effective_dart.py --site /tmp/ed/site-www --lints /tmp/ed/core \
      --flutter /tmp/ed/fpk --overlay "$F" --out "$F" --report
Then review `git diff`: new or dropped headings change ED-<slug> IDs (CONTRACTS.md).
"""
import argparse, json, os, re, sys

PAGES = [("style", "Style"), ("documentation", "Documentation"),
         ("usage", "Usage"), ("design", "Design")]
MENTION = re.compile(r"\{%\s*render\s+'linter-rule-mention\.md',\s*rules:'([^']*)'\s*%\}")
ATTR = re.compile(r"\s*\{:[^}]*\}\s*$")


def read(p):
    with open(p, encoding="utf-8") as f:
        return f.read()


def yaml_rules(p):
    rules, on = [], False
    for line in read(p).splitlines():
        s = line.strip()
        if s.startswith("rules:"):
            on = True
            continue
        if on:
            m = re.match(r"-\s*([A-Za-z0-9_]+)", s)
            if m:
                rules.append(m.group(1))
            elif s and not s.startswith("#") and not line.startswith(" "):
                on = False
    return rules


def parse_page(text):
    """Return [(subsection, [(heading, [lints])])]."""
    out, cur, g = [], None, None
    fence = False
    for line in text.splitlines():
        if line.lstrip().startswith("```"):
            fence = not fence
            continue
        if fence:
            continue
        if line.startswith("## "):
            cur = (ATTR.sub("", line[3:]).strip(), [])
            out.append(cur)
            g = None
        elif line.startswith("### "):
            g = (ATTR.sub("", line[4:]).strip(), [])
            cur[1].append(g)
        elif line.startswith("#### "):
            pass
        elif g is not None:
            m = MENTION.search(line)
            if m:
                for r in m.group(1).split(","):
                    r = r.strip()
                    if r and r not in g[1]:
                        g[1].append(r)
    return out


CELL_LINT = re.compile(r"`([A-Za-z0-9_]+)` \(([^)]*)\)")


def parse_overlay(text):
    """heading -> (lints in cell order, note)."""
    ov = {}
    for line in text.splitlines():
        if not line.startswith("| ") or line.startswith("| Guideline") or line.startswith("|---"):
            continue
        cells = [c.strip() for c in line.strip()[1:-1].split(" | ")]
        if len(cells) != 3:
            continue
        head, enf, note = cells
        lints = [m.group(1) for m in CELL_LINT.finditer(enf)]
        ov.setdefault(head, (lints, note))
    return ov


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--site", required=True)
    ap.add_argument("--lints", required=True)
    ap.add_argument("--flutter", required=True)
    ap.add_argument("--overlay", required=True)
    ap.add_argument("--out")
    ap.add_argument("--report", action="store_true")
    a = ap.parse_args()

    core = yaml_rules(os.path.join(a.lints, "pkgs/lints/lib/core.yaml"))
    rec = yaml_rules(os.path.join(a.lints, "pkgs/lints/lib/recommended.yaml"))
    flu = yaml_rules(os.path.join(a.flutter, "packages/flutter_lints/lib/flutter.yaml"))
    info = {r["name"]: r for r in json.loads(read(os.path.join(a.site, "src/data/linter_rules.json")))}
    lower = {k.lower(): k for k in info}
    overlay = parse_overlay(read(a.overlay))
    report = {"unknown_lints": [], "overlay_extra_lints": {}, "new_headings": [],
              "dropped_overlay_headings": []}

    def lint_set(name):
        for s, lst in (("core", core), ("recommended", rec), ("flutter", flu)):
            if name.lower() in [x.lower() for x in lst]:  # lints 7 respells two rules in lower case
                tag = s
                break
        else:
            tag = "opt-in"
        r = info.get(name) or info.get(lower.get(name.lower(), ""))
        if r is None:
            report["unknown_lints"].append(name)
        elif r.get("state") in ("deprecated", "removed"):
            tag += ", " + r["state"]
        return tag

    pages, total, judgment, seen = [], 0, 0, set()
    for slug, title in PAGES:
        secs = parse_page(read(os.path.join(a.site, "src/content/effective-dart", slug + ".md")))
        pages.append((title, secs))

    lines = []
    body = []
    for title, secs in pages:
        body += ["## " + title, "", ""]
        for sub, gs in secs:
            body += ["### " + sub, "", "| Guideline | Enforced by | Note |", "|---|---|---|"]
            for head, lints in gs:
                total += 1
                seen.add(head)
                ov_lints, note = overlay.get(head, ([], ""))
                if head not in overlay:
                    report["new_headings"].append(head)
                extra = [l for l in ov_lints if l not in lints
                         and l.lower() not in [x.lower() for x in lints]]
                if extra:
                    report["overlay_extra_lints"][head] = extra
                all_l = lints + extra
                if all_l:
                    enf = ", ".join("`%s` (%s)" % (l, lint_set(l)) for l in all_l)
                else:
                    enf = "**judgment**"
                    judgment += 1
                body.append("| %s | %s | %s |" % (head, enf, note))
            body.append("")
    report["dropped_overlay_headings"] = [h for h in overlay if h not in seen]

    contents = []
    for title, secs in pages:
        contents.append("- " + title)
        contents += ["  - " + s for s, _ in secs]

    head = """# Effective Dart — complete guideline checklist

Generated from the source of https://dart.dev/effective-dart (dart-lang/site-www,
`src/content/effective-dart/*.md`), %d guidelines. Every heading is verbatim.

**Enforced by** column:
- `lint_name` (set) — the analyzer rule that checks it, and where it's on by default:
  `core` / `recommended` (package:lints), `flutter` (package:flutter_lints, which
  includes recommended), or `opt-in` (must be enabled in `analysis_options.yaml`;
  `assets/analysis_options.yaml` enables the useful ones).
- **judgment** — no lint; you have to read the code. %d of %d guidelines.
  These are where an agent adds value over `dart analyze`, so check them deliberately.

Strength: **DO/DON'T** ≈ always · **PREFER/AVOID** = unless good reason ·
**CONSIDER** = context-dependent. Report findings at the strength of the rule.

Overarching themes: **be consistent** (code that looks different should *be*
different) and **be brief** (economical, not dense).

## Contents

""" % (total, judgment, total)
    out = head + "\n".join(contents) + "\n\nGrep for a keyword (`late`, `FutureOr`, `catch`, `getter`) instead of reading every row.\n\n" + "\n".join(body).rstrip("\n") + "\n"
    if a.out:
        with open(a.out, "w", encoding="utf-8") as f:
            f.write(out)
    else:
        sys.stdout.write(out)
    report.update(total=total, judgment=judgment)
    if a.report:
        json.dump(report, sys.stderr, indent=1)
        sys.stderr.write("\n")


if __name__ == "__main__":
    main()
