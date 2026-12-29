#!/usr/bin/env python3
"""Do the comments talk about the code, and not about how it came to be?

    python3 tools/check_comments.py              every file git knows
    python3 tools/check_comments.py FILE ...     only these

A comment is for whoever reads the code next: what it does, units, reasons,
traps. What changed in which version belongs in CHANGELOG.md, what is still
open in TODO.md. Those two are looked at as well: they talk about the game, not
about who wanted what or how it was tested.
Exit code 1 when something is found. Nothing but Python.
"""
import ast
import os
import re
import subprocess
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
MONTH = r"(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sept?|Oct|Nov|Dec)[a-z]*"
WISH = (r"I want|I would like|I'?d like|id like|I think|I dont|I don't|can we|could we|can you|could you|"
        r"let'?s (?:make|have|get|add|change|redo|remove|do)|we need|make sure|make it so|make them|"
        r"looks? (?:a bit |a little |so |really |too )?(?:weird|awkward|bad|off|wrong|janky|cheap)")
RULES = (
    ("names who wanted it", re.compile(r"\bcasper\b", re.I)),
    ("has a date", re.compile(r"\b%s\.? \d{1,2}\b(?!:)" % MONTH)),
    ("has a version", re.compile(r"\bv0[._]?\d{2,}(?:\.\d+)?\b|\bv0\.\d\b", re.I)),
    ("quotes a wish", re.compile(r'"[^"]*\b(?:%s)\b[^"]*"' % WISH, re.I)),
    ("belongs in the changelog", re.compile(r"\bCHANGELOG\b|\bTODO\.md\b|\bplaytest|\bround \d+[:,)]")),
)
# In the two lists a man of the crew may well be quoted with "could you".
NOTES = (RULES[0],
    ("quotes a wish", re.compile(r'"[^"]*\b(?:%s)\b[^"]*"' % WISH.replace("can you|could you|", ""), re.I)),
    ("says who decided", re.compile(r"\b(?:my|his|your) (?:picks?|calls? (?:on|to make)|reading)\b|\b(?:his|yours) to change\b", re.I)),
    ("is a test report", re.compile(r"^\W*(?:Checked|Tested|Measured)\b")),
)
# A version is worth keeping where it says which saves on disk a line is for.
SAVES = re.compile(r"\b(?:saves?|saved|campaigns?)\b", re.I)
SKIP = ("tools/check_comments.py",)

# Strings come first, so that a # or // inside one is no comment.
STRING = r'"""(?:\\.|[^\\])*?"""|\'\'\'(?:\\.|[^\\])*?\'\'\'|"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\''
HASH = re.compile(STRING + r"|(?P<c>#[^\n]*)", re.S)
SLASH = re.compile(r"(?P<c>//[^\n]*|/\*.*?\*/)", re.S)
LINE = re.compile(r"^[ \t]*(?P<c>#[^\n]*)", re.M)

ENTRY = re.compile(r"^(?P<c>[^\n]+)", re.M)


def kind(path):
    if path in ("CHANGELOG.md", "TODO.md"):
        return ENTRY
    if path.endswith((".gd", ".py")):
        return HASH
    if path.endswith((".gdshader", ".gdshaderinc")):
        return SLASH
    if path == ".gitignore" or (path.startswith("story/") and path.endswith(".txt")):
        return LINE
    return None


def comments(path, text):
    """[first line, the whole comment]: lines right under each other are one."""
    out = []
    end = -2
    for m in kind(path).finditer(text):
        c = m["c"]
        if c is None:
            if "shader_type" in m[0]:     # a shader written in a string has comments too
                out += [[text.count("\n", 0, m.start() + s.start()) + 1, s["c"]] for s in SLASH.finditer(m[0])]
            continue
        at = text.count("\n", 0, m.start("c")) + 1
        alone = text[text.rfind("\n", 0, m.start("c")) + 1:m.start("c")].strip() == ""
        words = re.sub(r"^[#/*! ]+", "", c, flags=re.M)
        if alone and at == end + 1 and kind(path) is not ENTRY:
            out[-1][1] += " " + words
        else:
            out.append([at, words])
        end = at + c.count("\n")
    if path.endswith(".py"):
        for n in ast.walk(ast.parse(text)):
            if isinstance(n, (ast.Module, ast.FunctionDef, ast.ClassDef)) and ast.get_docstring(n):
                out.append([n.body[0].lineno, ast.get_docstring(n)])
    return out


def about_saves(words, m):
    """Is the version there to say which saves on disk are meant?"""
    return SAVES.search(words[max(0, m.start() - 90):m.end() + 90]) is not None


def main():
    given = [os.path.relpath(os.path.abspath(a), ROOT).replace(os.sep, "/") for a in sys.argv[1:]]
    files = given or subprocess.check_output(["git", "-C", ROOT, "ls-files"], text=True).split("\n")
    bad = 0
    for path in files:
        full = os.path.join(ROOT, path)
        if kind(path) is None or path in SKIP or not os.path.exists(full):
            continue
        with open(full, encoding="utf-8") as f:
            text = f.read()
        for line, words in comments(path, text):
            for what, rule in NOTES if kind(path) is ENTRY else RULES:
                m = next((x for x in rule.finditer(words) if what != "has a version" or not about_saves(words, x)), None)
                if m is None:
                    continue
                bad += 1
                print("%s:%d %s: ...%s..." % (path, line, what, " ".join(words[max(0, m.start() - 30):m.end() + 30].split())))
    print("%d comment%s to look at" % (bad, "" if bad == 1 else "s") if bad else "Comments: all fine")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
