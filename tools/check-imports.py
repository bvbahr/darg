"""Fails when a simulation module could reach a device, a window, a renderer or a clock (D-F3G7J4PTL2L7V7IN).

The simulation is every file under sim/ and content/ of the pomar project, which it loads its values
through, tests included. `pomar test` proves they run with none of those; this keeps them that way. A
protected file may import only modules of the two trees, and std modules on the reviewed list; it may not
declare a foreign function, which would reach past imports altogether. The list is checked too: a module on
it that imports one off it would let the simulation in by the back door.

Imports are read from pomar's tokens, not lines, so an import indented, split over lines or renamed with
`as` is seen, and one inside a comment or a string is not.
"""

import argparse
import os
import sys

PROTECTED = ("sim", "content")
# The OS a module's sibling files are for (module.pmr, module_linux.pmr, ...): a build reads some of them, and
# a check of every one is never weaker.
OS_SUFFIXES = ("linux", "unix", "android", "macos", "windows", "wasm")
FOREIGN = {"extern", "#link", "#library"}


class Unreadable(Exception):
    """Text this check cannot tokenize; the compiler refuses it too, so the check fails rather than guess."""


def tokens(text):
    """The words, directives and strings of pomar source as (kind, value, line). A string with `${...}` in it
    has the value None, since it is not a constant; the code inside it is tokenized too."""
    out = []
    end = _scan(text, 0, out, closing=False)
    assert end == len(text)
    return out


def _scan(text, i, out, closing):
    n = len(text)
    depth = 0
    while i < n:
        c = text[i]
        if text.startswith("//", i):
            i = _line_end(text, i)
        elif text.startswith('"""', i):
            close = text.find('"""', i + 3)
            if close < 0:
                raise Unreadable(f"line {_line(text, i)}: unterminated raw string")
            out.append(("string", text[i + 3 : close], _line(text, i)))
            i = close + 3
        elif c == '"':
            i = _string(text, i, out)
        elif c == "c" and text.startswith("c'", i) and not _word_byte(text, i - 1):
            i = _char(text, i)
        elif c == "_" or c.isalpha():
            start = i
            while i < n and _word_byte(text, i):
                i += 1
            out.append(("word", text[start:i], _line(text, start)))
        elif c == "#":
            start = i
            i += 1
            while i < n and _word_byte(text, i):
                i += 1
            out.append(("directive", text[start:i], _line(text, start)))
        elif c == "{":
            depth += 1
            i += 1
        elif c == "}":
            if closing and depth == 0:
                return i + 1
            depth -= 1
            i += 1
        else:
            i += 1
    if closing:
        raise Unreadable("unterminated ${...} in a string")
    return i


def _string(text, i, out):
    start = i
    i += 1
    literal = True
    value = []
    while True:
        if i >= len(text) or text[i] == "\n":
            raise Unreadable(f"line {_line(text, start)}: unterminated string")
        c = text[i]
        if c == '"':
            out.append(("string", "".join(value) if literal else None, _line(text, start)))
            return i + 1
        if c == "\\":
            value.append(text[i : i + 2])
            literal = False   # an escaped path is not one this check reads as written
            i += 2
        elif text.startswith("${", i):
            literal = False
            i = _scan(text, i + 2, out, closing=True)
        else:
            value.append(c)
            i += 1


def _char(text, i):
    start = i
    i += 2
    while i < len(text) and text[i] not in "'\n":
        i += 2 if text[i] == "\\" else 1   # an escape: \n, \x08, é
    if i >= len(text) or text[i] != "'":
        raise Unreadable(f"line {_line(text, start)}: unterminated byte literal")
    return i + 1


def _word_byte(text, i):
    return 0 <= i < len(text) and (text[i] == "_" or text[i].isalnum())


def _line_end(text, i):
    end = text.find("\n", i)
    return len(text) if end < 0 else end


def _line(text, i):
    return text.count("\n", 0, i) + 1


def imports(toks):
    """The imports among toks as (path or None when unreadable, line)."""
    found = []
    for at, (kind, value, line) in enumerate(toks):
        if kind == "word" and value == "import":
            following = toks[at + 1] if at + 1 < len(toks) else None
            readable = following is not None and following[0] == "string" and following[1] is not None
            found.append((following[1] if readable else None, line))
    return found


def module_files(base):
    """The files of the module at base (a path without .pmr): base.pmr and its OS siblings, or every file of
    the folder base when base/<name>.pmr makes it a folder module. Test files are never part of a module."""
    name = os.path.basename(base)
    if os.path.isfile(os.path.join(base, name + ".pmr")):
        return sorted(
            os.path.join(base, f) for f in os.listdir(base) if f.endswith(".pmr") and not f.endswith("_test.pmr")
        )
    candidates = [base + ".pmr"] + [f"{base}_{suffix}.pmr" for suffix in OS_SUFFIXES]
    return [f for f in candidates if os.path.isfile(f)]


def read_tokens(path):
    with open(path, encoding="utf-8") as file:
        return tokens(file.read())


def read_allowed(path):
    allowed = {}
    with open(path, encoding="utf-8") as file:
        for number, line in enumerate(file, 1):
            entry = line.split("#", 1)[0].strip()
            if entry:
                allowed[entry] = number
    return allowed


def check_allowed(allowed, list_name, std):
    """The refusals of the list itself: a module on it that is missing or imports one off it."""
    refusals = []
    for module, number in allowed.items():
        where = f"{list_name}:{number}"
        if not module.startswith("std/"):
            refusals.append(f"{where}: {module}: the list holds std modules only")
            continue
        files = module_files(os.path.join(std, module[len("std/") :]))
        if not files:
            refusals.append(f"{where}: {module}: the pinned pomar has no such module")
        for path in files:
            try:
                toks = read_tokens(path)
            except Unreadable as error:
                refusals.append(f"{where}: {module}: cannot read {os.path.basename(path)}: {error}")
                continue
            for imported, _ in imports(toks):
                if imported is None:
                    refusals.append(f"{where}: {module} has an import this check cannot read")
                elif imported not in allowed:
                    refusals.append(f"{where}: {module} imports {imported}, which is not on the list")
            if any(kind in ("word", "directive") and value in FOREIGN for kind, value, _ in toks):
                refusals.append(f"{where}: {module} declares a foreign function")
    return refusals


def verdict(imported, importer, project, allowed):
    """Why the protected file importer may not import imported, or None when it may."""
    if imported is None:
        return "write it as a plain string, with no escape or ${...}, so this check can read it"
    if imported.startswith("std/"):
        return None if imported in allowed else f"{imported} is not a reviewed std module"
    if imported.startswith("../") or imported.startswith("./"):
        here = os.path.relpath(os.path.dirname(importer), project)
        logical = os.path.normpath(os.path.join(here, imported))
    else:
        logical = os.path.normpath(imported)
    root = logical.split(os.sep, 1)[0]
    if root not in PROTECTED or logical == root:
        return "a simulation module may import only std, sim/ and content/"
    if not module_files(os.path.join(project, logical)):
        return f"{logical} is not a module of the project"
    return None


def protected_files(project):
    for tree in PROTECTED:
        for folder, folders, files in os.walk(os.path.join(project, tree)):
            folders.sort()
            for name in sorted(files):
                if name.endswith(".pmr"):
                    yield os.path.join(folder, name)


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--std", required=True, help="the pinned pomar's std folder")
    parser.add_argument("--allow", required=True, help="the reviewed std modules, one per line")
    parser.add_argument("project", help="the pomar project folder (src)")
    args = parser.parse_args()

    allowed = read_allowed(args.allow)
    refusals = check_allowed(allowed, args.allow, args.std)
    for path in protected_files(args.project):
        try:
            toks = read_tokens(path)
        except Unreadable as error:
            refusals.append(f"{path}: cannot read it: {error}")
            continue
        for imported, line in imports(toks):
            why = verdict(imported, path, args.project, allowed)
            if why:
                written = "an unreadable path" if imported is None else f'"{imported}"'
                refusals.append(f"{path}:{line}: import {written}: {why}")
        for kind, value, line in toks:
            if kind in ("word", "directive") and value in FOREIGN:
                refusals.append(f"{path}:{line}: {value}: a simulation module may not declare a foreign function")
    for refusal in dict.fromkeys(refusals):   # a module's files may repeat one another's refusal
        print(refusal, file=sys.stderr)
    return 1 if refusals else 0


if __name__ == "__main__":
    sys.exit(main())
