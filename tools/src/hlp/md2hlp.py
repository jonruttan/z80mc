#!/usr/bin/env python3
"""Turn the handbook's Markdown into the front panel's HELP outline (.HLP).

Source format (docs/handbook/README.md says more):
  # Domain {NAME}        ## Topic {NAME}        ### Sub-topic {NAME}
  ```panel               lines of panel text, one HELP text line each
  ...
  ```
  <!-- ops: 1.. ed1.0 -->  opcode link keys for the heading above
Everything else is prose for reading on a computer and is ignored.

Outline format, as the panel reads it from the SD card:
  a line starting '*' is a heading, nested under the nearest heading
  above it that is indented less; any other line is text under the
  heading above it; blank lines and lines starting ';' are skipped.
  A line ';@ KEY KEY ...' straight after a heading lists the opcodes
  that page explains, for the disassembler to link to; readers that do
  not know keys skip it as a comment.

Opcode key: an optional prefix (cb ed dd fd ddcb fdcb), then the three
octal digits x y z of the opcode byte, each 0-7, '.' for any, or a set
such as [0246] or [4-7]. The key covering the fewest opcodes wins, the
first in file order on a tie; a dd/fd form with no key of its own uses
its HL page (dd176 -> 176), and a ddcb/fdcb form its cb page.

  md2hlp.py FILE... [-o OUT.HLP] [--split DIR] [--check] [--strict] [--opmap]
"""

import argparse
import itertools
import os
import re
import sys

NAME_MAX = 6          # digits beside the tree line
LINE_MAX = 12         # a panel line longer than this slides a long way
HARD = set("KMVWX")   # letters the seven-segment font draws badly

HEADING = re.compile(r"^(#{1,4})\s+(.*?)\s*\{([^{}]*)\}\s*$")
BARE_HEADING = re.compile(r"^#{1,6}\s")
FENCE = re.compile(r"^(```+|~~~+)\s*([A-Za-z0-9_-]*)\s*$")
OPS_LINE = re.compile(r"^\s*<!--\s*ops:(.*?)-->\s*$")
OPS_KEY = re.compile(r"^(ddcb|fdcb|cb|ed|dd|fd)?((?:[0-7.]|\[[0-7-]+\]){3})$")
DIGIT = re.compile(r"[0-7.]|\[[0-7-]+\]")


class Node:
    def __init__(self, level, title, name, where):
        self.level = level
        self.title = title
        self.name = name
        self.where = where
        self.panel = []
        self.panels = 0
        self.ops = []         # opcode keys, as written
        self.opsets = []      # (prefix, [set of digits] x 3) for each key
        self.children = []


class Report:
    def __init__(self):
        self.errors = []
        self.warnings = []

    def error(self, where, msg):
        self.errors.append(f"{where}: error: {msg}")

    def warn(self, where, msg):
        self.warnings.append(f"{where}: warning: {msg}")


def parse(paths, rep):
    root = Node(0, "", "", "")
    stack = [root]
    for path in paths:
        with open(path, encoding="utf-8") as f:
            lines = f.read().splitlines()
        fence = None          # the fence string while inside a code block
        panel = None          # the Node taking panel lines, or None
        for n, line in enumerate(lines, 1):
            where = f"{path}:{n}"
            if fence:
                if line.strip().startswith(fence) and line.strip().strip(fence[0]) == "":
                    fence = None
                    panel = None
                elif panel is not None:
                    take_panel_line(panel, line, where, rep)
                continue
            m = FENCE.match(line)
            if m:
                fence = m.group(1)
                if m.group(2) == "panel":
                    node = stack[-1]
                    if node is root:
                        rep.error(where, "panel block before any heading")
                    else:
                        node.panels += 1
                        if node.panels > 1:
                            rep.error(where, f"second panel block under '{node.title}'")
                        panel = node
                continue
            m = OPS_LINE.match(line)
            if m:
                node = stack[-1]
                if node is root:
                    rep.error(where, "opcode keys before any heading")
                elif node.ops:
                    rep.error(where, f"second ops line under '{node.title}'")
                else:
                    take_ops(node, m.group(1), where, rep)
                continue
            m = HEADING.match(line)
            if m:
                level = len(m.group(1))
                title, name = m.group(2), m.group(3).strip()
                check_name(name, where, rep)
                while stack[-1].level >= level:
                    stack.pop()
                parent = stack[-1]
                if level > parent.level + 1:
                    rep.error(where, f"'{title}' skips a level under '{parent.title or 'the top'}'")
                node = Node(level, title, name, where)
                if any(c.name == name for c in parent.children):
                    rep.error(where, f"menu name {name!r} used twice under '{parent.title or 'the top'}'")
                parent.children.append(node)
                stack.append(node)
                continue
            if BARE_HEADING.match(line):
                rep.error(where, "heading without a {NAME}")
        if fence:
            rep.error(f"{path}:{len(lines)}", "code block not closed")
    return root


def check_name(name, where, rep):
    if not name:
        rep.error(where, "empty menu name")
        return
    if len(name) > NAME_MAX:
        rep.error(where, f"menu name {name!r} is {len(name)} characters (most is {NAME_MAX})")
    if name != name.upper():
        rep.warn(where, f"menu name {name!r} is not in capitals")
    hard = sorted(set(name.upper()) & HARD)
    if hard:
        rep.warn(where, f"menu name {name!r} has {''.join(hard)}, which draw badly")
    if name[0] in "*;" or not all(" " <= c <= "~" for c in name):
        rep.error(where, f"menu name {name!r} has a character the outline cannot carry")


def take_panel_line(node, line, where, rep):
    text = line.strip()
    if not text:
        return
    if text[0] in "*;":
        rep.error(where, f"panel line {text!r} starts with {text[0]!r}")
        return
    if not all(" " <= c <= "~" for c in text):
        rep.error(where, f"panel line {text!r} has a character the font does not have")
        return
    if len(text) > LINE_MAX:
        rep.warn(where, f"panel line {text!r} is {len(text)} characters")
    node.panel.append(text)


def take_ops(node, text, where, rep):
    keys = text.split()
    if not keys:
        rep.error(where, "empty ops line")
    for k in keys:
        m = OPS_KEY.match(k)
        if not m:
            rep.error(where, f"opcode key {k!r} is not prefix + three octal digits")
            continue
        digits = []
        for d in DIGIT.findall(m.group(2)):
            if d == ".":
                digits.append(set(range(8)))
            elif d.startswith("["):
                got = set()
                for a, b in re.findall(r"([0-7])(?:-([0-7]))?", d[1:-1]):
                    got.update(range(int(a), int(b or a) + 1))
                digits.append(got)
            else:
                digits.append({int(d)})
        if max(digits[0]) > 3:
            rep.error(where, f"opcode key {k!r}: the first digit, x, is 0-3")
            continue
        node.ops.append(k)
        node.opsets.append((m.group(1) or "", digits))


def documented():
    """Every documented opcode as (prefix, x, y, z, mnemonic), from opcodes.py."""
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    try:
        import opcodes as oc
    finally:
        sys.path.pop(0)
    pages = [("", oc.base), ("cb", oc.cb), ("ed", oc.ed),
             ("dd", lambda o: oc.index(o, "IX")), ("fd", lambda o: oc.index(o, "IY")),
             ("ddcb", lambda o: oc.index_cb(o, "IX")), ("fdcb", lambda o: oc.index_cb(o, "IY"))]
    out = []
    for prefix, decode in pages:
        for op in range(256):
            ins = decode(op)
            if isinstance(ins, oc.Op):
                out.append((prefix, op >> 6, (op >> 3) & 7, op & 7, ins.mn))
    return out


def norm_key(prefix, digits):
    """A key as the outline carries it: '.', one digit, or an explicit set; no ranges."""
    out = prefix
    for d in digits:
        if len(d) == 8:
            out += "."
        elif len(d) == 1:
            out += str(next(iter(d)))
        else:
            out += "[" + "".join(str(v) for v in sorted(d)) + "]"
    return out


def key_size(digits):
    n = 1
    for d in digits:
        n *= len(d)
    return n


def resolve(root):
    """Map each documented opcode to the page its keys choose.

    Returns (documented list, {opcode: (node, path)}, ties, keyed pages).
    """
    pages = []
    def walk(node, path):
        for c in node.children:
            p = path + [c.name]
            if c.opsets:
                pages.append((c, "/".join(p)))
            walk(c, p)
    walk(root, [])
    best = {}
    ties = []
    order = 0
    for node, path in pages:
        for prefix, digits in node.opsets:
            size = key_size(digits)
            for x, y, z in itertools.product(*digits):
                k = (prefix, x, y, z)
                if k not in best or size < best[k][0]:
                    best[k] = (size, order, node, path)
                elif size == best[k][0] and best[k][2] is not node:
                    ties.append((k, size, path))
            order += 1
    fallback = {"dd": "", "fd": "", "ddcb": "cb", "fdcb": "cb"}
    ops = documented()
    chosen = {}
    for prefix, x, y, z, mn in ops:
        k = (prefix, x, y, z)
        hit = best.get(k)
        if hit is None and prefix in fallback:
            hit = best.get((fallback[prefix], x, y, z))
        if hit:
            chosen[k] = (hit[2], hit[3])
    return ops, chosen, ties, pages, best


def key_text(prefix, x, y, z):
    return f"{prefix}{x}{y}{z}"


def check_ops(root, rep):
    """Report documented opcodes no page covers, keys that cover none, and ties."""
    try:
        ops, chosen, ties, pages, best = resolve(root)
    except ImportError as e:
        rep.warn("opcodes.py", f"cannot list the opcodes ({e}); coverage not checked")
        return None
    if not pages:
        return None
    known = {(p, x, y, z) for p, x, y, z, _ in ops}
    for node, path in pages:
        for (prefix, digits), text in zip(node.opsets, node.ops):
            hits = [k for k in itertools.product(*digits) if (prefix,) + k in known]
            if not hits:
                rep.warn(node.where, f"opcode key {text!r} matches no documented opcode")
    missing = [(p, x, y, z, mn) for p, x, y, z, mn in ops if (p, x, y, z) not in chosen]
    for p, x, y, z, mn in missing[:40]:
        rep.warn("opcodes", f"no page explains {key_text(p, x, y, z)} {mn}")
    if len(missing) > 40:
        rep.warn("opcodes", f"... and {len(missing) - 40} more opcodes with no page (--opmap lists them)")
    seen = set()
    for k, size, second in ties:
        first = best[k][3]
        if k in known and best[k][0] == size and (first, second) not in seen:
            seen.add((first, second))
            rep.warn("opcodes", f"{first} and {second} tie on {key_text(*k)}; {first} wins")
    return len(ops), len(ops) - len(missing)


def check_tree(node, rep):
    for c in node.children:
        if not c.children and not c.panel:
            rep.error(c.where, f"'{c.title}' has no panel text")
        check_tree(c, rep)


def emit(node, out, depth=0):
    for c in node.children:
        out.append(" " * depth + "*" + c.name)
        if c.opsets:
            out.append(";@ " + " ".join(norm_key(p, d) for p, d in c.opsets))
        out.extend(c.panel)
        emit(c, out, depth + 1)


def header(paths):
    return [
        "; z80mc HELP outline, made by tools/src/hlp/md2hlp.py",
        "; from " + ", ".join(os.path.basename(p) for p in paths) + ". Edit those, not this.",
    ]


def file_name(domain):
    base = re.sub(r"[^A-Z0-9]", "", domain.name.upper())[:8] or "HELP"
    return base + ".HLP"


def count(node, stats):
    for c in node.children:
        stats["levels"][c.level] = stats["levels"].get(c.level, 0) + 1
        stats["lines"] += len(c.panel)
        for t in c.panel:
            stats["longest"] = max(stats["longest"], len(t))
        count(c, stats)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("files", nargs="+", help="handbook Markdown, in order")
    ap.add_argument("-o", "--output", help="write the whole outline here (default: standard output)")
    ap.add_argument("--split", metavar="DIR", help="write one DOMAIN.HLP per domain into DIR")
    ap.add_argument("--check", action="store_true", help="only report; write nothing")
    ap.add_argument("--strict", action="store_true", help="treat warnings as errors")
    ap.add_argument("--opmap", action="store_true",
                    help="print each documented opcode and the page its keys choose; write nothing")
    args = ap.parse_args()

    rep = Report()
    root = parse(args.files, rep)
    check_tree(root, rep)
    covered = check_ops(root, rep)

    if args.opmap:
        ops, chosen, _, _, _ = resolve(root)
        for p, x, y, z, mn in ops:
            hit = chosen.get((p, x, y, z))
            print(f"{key_text(p, x, y, z):8} {mn:16} {hit[1] if hit else '-'}")
        return 0

    for msg in rep.warnings + rep.errors:
        print(msg, file=sys.stderr)
    failed = rep.errors or (args.strict and rep.warnings)

    if args.check:
        stats = {"levels": {}, "lines": 0, "longest": 0}
        count(root, stats)
        names = {1: "domains", 2: "topics", 3: "sub-topics", 4: "level-4 headings"}
        parts = [f"{stats['levels'][k]} {names[k]}" for k in sorted(stats["levels"])]
        print(", ".join(parts) + f"; {stats['lines']} panel lines, longest {stats['longest']}",
              file=sys.stderr)
        if covered:
            print(f"{covered[1]} of {covered[0]} documented opcodes have a page", file=sys.stderr)
        print(f"{len(rep.errors)} errors, {len(rep.warnings)} warnings", file=sys.stderr)
        return 1 if failed else 0
    if failed:
        return 1

    if args.split:
        os.makedirs(args.split, exist_ok=True)
        for d in root.children:
            out = header(args.files)
            holder = Node(0, "", "", "")
            holder.children = [d]
            emit(holder, out)
            path = os.path.join(args.split, file_name(d))
            with open(path, "w", encoding="ascii", newline="\r\n") as f:
                f.write("\n".join(out) + "\n")
    if args.output or not args.split:
        out = header(args.files)
        emit(root, out)
        text = "\n".join(out) + "\n"
        if args.output:
            with open(args.output, "w", encoding="ascii", newline="\r\n") as f:
                f.write(text)
        else:
            sys.stdout.write(text)
    return 0


if __name__ == "__main__":
    sys.exit(main())
