"""Fails when a simulation module could reach a device, a window, a renderer or a clock (D-F3G7J4PTL2L7V7IN).

The simulation is every file under sim/ and content/ of the pomar project, which it loads its values
through, tests included. `pomar test` proves they run with none of those; this keeps them that way. A
protected file may import only modules of the two trees, and std modules on the reviewed list; it may not
declare a foreign function or bring in foreign code, which would reach past imports altogether, and may not
be a symbolic link, which pomar would follow out of the trees.

The list is checked too, since a module on it is a way in. It must be closed under std's own imports. It
must hold the prelude, the std modules pomar gives every file without an import, since a protected file has
those whether the list names them or not. A foreign function a listed module declares must be on the list
by the name it links to: the runtime calls behind memory, text and dying were read once, and a pomar bump
that adds one, say a clock read inside core, fails here until it is read as well. Foreign code brought in
whole is refused there too, since no list could name what it does.

One module outside the two trees is reachable: the Box3D binding in physics/, named with each foreign function
it declares and each library it links in toolchain/sim-physics.txt. Only files under sim/ may import it, by the
relative path that reaches it, spelled as pomar opens it from the importing file and no other way. It is checked as a module of the simulation is, but it may declare the foreign
functions and link the libraries the list names, so what the simulation reaches through it is closed too: it
may import only the std modules on the reviewed list and the other modules the physics list names (in the spelling
pomar opens them by from it), and a Box3D call that reads a clock or a file is a line on the list someone had to write. A module of it may have
a test sibling, which pomar loads into every test build that reaches it and which is how a test reads the module's private
names: it is read like the module, may import the same reviewed modules, and declares no foreign function, links no library
and brings in no C source of its own (a test that needs those lives in a module beside it).

What this defends against: a convention would not survive a pomar bump or a hurried edit (D-UNQS4ACRPKGABQ33),
so this guards against accidental reach (an import, a foreign declaration or a library the simulation was not
meant to have) and against toolchain drift (a new runtime call under a std module). It does not defend against
source written to fool it, such as a bare CR inside a comment, a malformed escape or a triple-quoted newline: that
is code review's to catch. The lexical check above is the fast first line, a hand-written reader of pomar's
tokens that names the file and line. The backstop is the authority: once the lexical check passes, pomar itself
builds the admitted files, alone, into C, and what it declares must be on the lists. It covers the native Linux
builds darg ships, debug and release, and no other target.

Imports are read from pomar's tokens, not lines, so an import indented, split over lines or renamed with
`as` is seen, and one inside a comment or a string is not.
"""

import argparse
import glob
import os
import re
import shutil
import signal
import subprocess
import sys
import tempfile

PROTECTED = ("sim", "content")
# An import path is read the way pomar's lexer reads a plain string: no escape, no raw, triple-quoted or
# interpolated form, no space, so what this check reads is the path pomar opens.
HEX_ESCAPE = re.compile(r"[0-9A-Fa-f]{2}")
IMPORT_PATH = re.compile(r"[A-Za-z0-9_./-]+")
# The tree whose modules may import the physics binding.
PHYSICS_IMPORTERS = ("sim",)
# Where the binding's modules are, from the project folder: beside it, not in it.
PHYSICS_ROOT = "../physics"
# pomar's loader names its prelude in a table of {"file", "std_file", ...} rows in load_prelude.
PRELUDE_ROW = re.compile(r'\{"(\w+)",\s*"std_\1",')
# The OS a module's sibling files are for (module.pmr, module_linux.pmr, ...): a build reads some of them, and
# a check of every one is never weaker.
OS_SUFFIXES = ("linux", "unix", "android", "macos", "windows", "wasm")
# The directives that bring foreign code into a program whole, C sources and JavaScript included, with no extern
# declaration to name what is called: no protected file and no reviewed module may have one.
FOREIGN_SOURCES = {"#c_source", "#framework", "#js_source", "#library"}
FOREIGN = {"extern", "#link"} | FOREIGN_SOURCES
# What may stand between a declaration's #link("symbol") and its extern, in any order: the prefixes pomar's
# parser reads before any declaration, short of those it refuses on an extern by name: #builtin, #decl, #impl
# and #export. #unsafe is refused there too, but only once read, so it is passed over here as well.
DECLARATION_PREFIX = {("word", "pub"), ("directive", "#alloc"), ("directive", "#unsafe"), ("directive", "#packed")}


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
            out.append(("string", None, _line(text, i)))   # pomar drops its opening newline and its indentation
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
            if text[start:i] in FOREIGN_SOURCES and _has_override(text, i):
                out.append(("override", text[start:i], _line(text, start)))   # before it: its string follows it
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


def _skip_trivia(text, i):
    """The index after the spaces, newlines and // comments from i: all pomar's lexer skips between tokens."""
    while i < len(text):
        if text[i] in " \t\r\n":
            i += 1
        elif text.startswith("//", i):
            i = _line_end(text, i)
        else:
            return i
    return i


def _has_override(text, i):
    """Whether the directive whose name ends at i is #library("name", ...) with a comma after the name: a
    per-platform override linking a library no list read. Whatever is not a name in plain quotes counts as one."""
    i = _skip_trivia(text, i)
    if not text.startswith("(", i):
        return True
    i = _skip_trivia(text, i + 1)
    if not text.startswith('"', i):
        return True
    i += 1
    while i < len(text) and text[i] not in '"\n':
        i += 2 if text[i] == "\\" else 1
    if not text.startswith('"', i):
        return True
    return not text.startswith(")", _skip_trivia(text, i + 1))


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
            _check_hex_escape(text, i)
            value.append(text[i : i + 2])
            literal = False   # an escaped path is not one this check reads as written
            i += 2
        elif text.startswith("${", i):
            literal = False
            i = _scan(text, i + 2, out, closing=True)
        else:
            value.append(c)
            i += 1


def _check_hex_escape(text, i):
    """pomar takes the two bytes after a \\x as the escape's digits without checking them, so `"\\x"1"` ends its
    string where this check's reading would not: a \\x without two hex digits is refused, not read."""
    if text.startswith("x", i + 1) and not HEX_ESCAPE.match(text, i + 2):
        raise Unreadable(f"line {_line(text, i)}: a \\x escape needs two hexadecimal digits")


def _char(text, i):
    start = i
    i += 2
    while i < len(text) and text[i] not in "'\n":
        if text[i] == "\\":
            _check_hex_escape(text, i)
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
            path = following[1] if following is not None and following[0] == "string" else None
            found.append((path if path is not None and IMPORT_PATH.fullmatch(path) else None, line))
    return found


def foreign_functions(toks):
    """The foreign functions among toks as (the symbol each links to, or None when unreadable, line): the name
    in the declaration's #link, however far before its extern and over however many lines, else the function's
    own name."""
    found = []
    for at, (kind, value, line) in enumerate(toks):
        if (kind, value) != ("word", "extern"):
            continue
        symbol = None
        if at + 2 < len(toks) and toks[at + 1][:2] == ("word", "fn") and toks[at + 2][0] == "word":
            symbol = toks[at + 2][1]
        before = at - 1
        while before >= 0 and toks[before][:2] in DECLARATION_PREFIX:
            before -= 1
        if before >= 1 and toks[before][0] == "string" and toks[before - 1][:2] == ("directive", "#link"):
            symbol = toks[before][1]
        elif before >= 0 and toks[before][:2] == ("directive", "#link"):
            symbol = None
        found.append((symbol, line))
    return found


def foreign_sources(toks):
    """The directives among toks that bring in foreign code whole, as (directive, line)."""
    return [(value, line) for kind, value, line in toks if kind == "directive" and value in FOREIGN_SOURCES]


def is_test_file(name):
    """Whether pomar takes a file of a folder module for a test file: a stem before `_test.pmr` (is_test_name in
    pomar's src/util.c), so a file named exactly `_test.pmr` is an ordinary file of the module and goes into
    production builds."""
    return name.endswith("_test.pmr") and len(name) > len("_test.pmr")


def module_files(base):
    """The files of the module at base (a path without .pmr): base.pmr and its OS siblings, or every file of
    the folder base when base/<name>.pmr makes it a folder module. Test files are named by test_siblings."""
    name = os.path.basename(base)
    if os.path.isfile(os.path.join(base, name + ".pmr")):
        return sorted(
            os.path.join(base, f) for f in os.listdir(base) if f.endswith(".pmr") and not is_test_file(f)
        )
    candidates = [base + ".pmr"] + [f"{base}_{suffix}.pmr" for suffix in OS_SUFFIXES]
    return [f for f in candidates if os.path.isfile(f)]


def test_siblings(base):
    """The test files of the module at base, which pomar loads into every test build that imports the module
    whether or not their tests run: base_test.pmr and its OS siblings, or every _test file of a folder module."""
    name = os.path.basename(base)
    if os.path.isfile(os.path.join(base, name + ".pmr")):
        return sorted(os.path.join(base, f) for f in os.listdir(base) if is_test_file(f))
    candidates = [f"{base}_test.pmr"] + [f"{base}_{suffix}_test.pmr" for suffix in OS_SUFFIXES]
    return [f for f in candidates if os.path.isfile(f)]


def read_tokens(path):
    # newline="": pomar ends a // comment at \n only, and reads a bare \r as part of it
    with open(path, encoding="utf-8", newline="") as file:
        return tokens(file.read())


def read_allowed(path):
    """The list's std modules, foreign functions and emitted symbols, each with its line:
    `std/name`, `extern symbol` and `emitted symbol` (what pomar's code generator calls)."""
    modules, externs, emitted = {}, {}, {}
    with open(path, encoding="utf-8") as file:
        for number, line in enumerate(file, 1):
            words = line.split("#", 1)[0].split()
            if len(words) == 2 and words[0] == "extern":
                externs[words[1]] = number
            elif len(words) == 2 and words[0] == "emitted":
                emitted[words[1]] = number
            elif words:
                modules[" ".join(words)] = number
    return modules, externs, emitted


def read_physics(path):
    """The binding the list admits, each entry with its line: `module ../physics/name`, `library name` (what a
    #library links) and `extern symbol`."""
    entries = {"module": {}, "library": {}, "extern": {}}
    refusals = []
    with open(path, encoding="utf-8") as file:
        for number, line in enumerate(file, 1):
            words = line.split("#", 1)[0].split()
            if not words:
                continue
            if len(words) != 2 or words[0] not in entries:
                refusals.append(f"{path}:{number}: a line is `module`, `library` or `extern` and one name")
            elif words[0] == "module" and not _in_physics(words[1]):
                refusals.append(f"{path}:{number}: {words[1]}: a module of the list is one file of {PHYSICS_ROOT}/")
            else:
                entries[words[0]][words[1]] = number
    return entries, refusals


def _in_physics(logical):
    """Whether logical, as a path from the project, names a module straight under the physics folder."""
    return os.path.normpath(logical) == logical and logical.startswith(PHYSICS_ROOT + "/") and logical.count("/") == 2


def read_prelude(pomar):
    """The std modules pomar gives every file without an import, as the pinned pomar's loader names them."""
    with open(os.path.join(pomar, "src", "load.c"), encoding="utf-8") as file:
        prelude = [f"std/{name}" for name in PRELUDE_ROW.findall(file.read())]
    if not prelude:
        sys.exit("tools/check-imports.py: cannot find the prelude in the pinned pomar's src/load.c")
    return prelude


def check_allowed(modules, externs, list_name, std, prelude):
    """The refusals of the list itself: a module on it that is missing, imports one off it or declares a
    foreign function off it; a prelude module off it; a foreign function on it that no module declares."""
    refusals = [
        f"{list_name}: {module}: every pomar file has it without an import, so the list must hold it"
        for module in prelude
        if module not in modules
    ]
    declared = set()
    for module, number in modules.items():
        where = f"{list_name}:{number}"
        if not module.startswith("std/"):
            refusals.append(f"{where}: {module}: the list holds std modules and their extern functions only")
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
                elif imported not in modules:
                    refusals.append(f"{where}: {module} imports {imported}, which is not on the list")
            for symbol, line in foreign_functions(toks):
                declared.add(symbol)
                if symbol is None:
                    refusals.append(f"{where}: {module} declares a foreign function this check cannot name")
                elif symbol not in externs:
                    refusals.append(f"{where}: {module} calls the foreign {symbol}, which is not on the list")
            for directive, _ in foreign_sources(toks):
                refusals.append(f"{where}: {module} brings in foreign code with {directive}, which no list admits")
    for symbol, number in externs.items():
        if symbol not in declared:
            refusals.append(f"{list_name}:{number}: extern {symbol}: no module on the list declares it")
    return refusals


def _is_listed_sibling(imported, importer, project, listed):
    """Whether imported names a module of the physics list, in the one spelling pomar opens it by from importer."""
    logical, canonical = normal_form(imported, importer, project, listed)
    return logical in listed and imported == canonical


def check_physics(entries, list_name, project, allowed):
    """The refusals of the physics modules the list admits: one that is missing, a symbolic link, importing
    anything but a reviewed std module, declaring a foreign function or linking a library off the list, or
    bringing in foreign code whole; a function or library on the list that no module of it uses."""
    refusals = []
    declared, linked = set(), set()
    for module, number in entries["module"].items():
        where = f"{list_name}:{number}"
        files = [os.path.normpath(path) for path in module_files(os.path.join(project, module))]
        if not files:
            refusals.append(f"{where}: {module}: no such module")
        # A test sibling is read as the module is, and pomar loads it into every test build that reaches the module,
        # so it may bring in nothing foreign: no extern, no library, no C source (the module's own are the list's).
        tests = [os.path.normpath(path) for path in test_siblings(os.path.join(project, module))]
        for path in files + tests:
            if os.path.islink(path):
                refusals.append(f"{path}: a symbolic link: the physics binding's files must be its own")
                continue
            try:
                toks = read_tokens(path)
            except Unreadable as error:
                refusals.append(f"{path}: cannot read it: {error}")
                continue
            for imported, line in imports(toks):
                if imported is None:
                    refusals.append(f"{path}:{line}: import an unreadable path: write it as a plain string")
                elif imported not in allowed and not _is_listed_sibling(imported, path, project, entries["module"]):
                    refusals.append(
                        f"{path}:{line}: import \"{imported}\": a physics module may import only reviewed std modules "
                        "and the physics modules the list names, spelled as pomar opens them from the importing file"
                    )
            for symbol, line in foreign_functions(toks):
                if path in tests:
                    refusals.append(f"{path}:{line}: extern: a test file of a physics module declares no foreign function")
                    continue
                declared.add(symbol)
                if symbol is None:
                    refusals.append(f"{path}:{line}: extern: a foreign function this check cannot name")
                elif symbol not in entries["extern"]:
                    refusals.append(f"{path}:{line}: extern {symbol}: not on {list_name}")
            for at, (kind, value, line) in enumerate(toks):
                if path in tests and (kind, value) == ("directive", "#library"):
                    refusals.append(f"{path}:{line}: #library: a test file of a physics module links no library")
                elif (kind, value) == ("directive", "#library"):
                    following = toks[at + 1] if at + 1 < len(toks) else None
                    name = following[1] if following is not None and following[0] == "string" else None
                    linked.add(name)
                    if name not in entries["library"]:
                        refusals.append(f"{path}:{line}: #library {name or '(unreadable)'}: not on {list_name}")
                elif kind == "override":
                    refusals.append(f"{path}:{line}: {value}: a platform override links a library no list names")
                elif kind == "directive" and value in FOREIGN_SOURCES:
                    refusals.append(f"{path}:{line}: {value}: a physics module may not bring in foreign code")
    for symbol, number in entries["extern"].items():
        if symbol not in declared:
            refusals.append(f"{list_name}:{number}: extern {symbol}: no module on the list declares it")
    for name, number in entries["library"].items():
        if name not in linked:
            refusals.append(f"{list_name}:{number}: library {name}: no module on the list links it")
    return refusals


def not_normal(imported, canonical):
    """Why imported may not be read as the module this check read, or None when it is its own normal form.
    pomar normalizes a relative path in its text and opens the result, but opens a project-relative one as
    written, through whatever symbolic link a folder of it is: link/../sim/x is not sim/x, and may open
    another file than the one this check read."""
    if imported != canonical:
        return f"import it as \"{canonical}\", the normal form of the path, and no other way"
    return None


def normal_form(imported, importer, project, physics):
    """The module path imported names, and the one spelling of it pomar opens as this check read it."""
    relative = imported.startswith("../") or imported.startswith("./")
    here = os.path.relpath(os.path.dirname(importer), project)
    logical = os.path.normpath(os.path.join(here, imported) if relative else imported)
    # The binding lies outside the project folder, so only a path from the importer reaches it.
    if relative or logical in physics:
        spelling = os.path.relpath(os.path.join(project, logical), os.path.dirname(importer))
        return logical, spelling if spelling.startswith("../") else "./" + spelling
    return logical, logical


# The backstop: pomar's own account of the files it loaded and the C it made of them.
# The lexical check above reads the simulation's source by hand, fast, and a hand-copied reader of pomar's
# syntax can differ from pomar's. So the files it admitted are given to pomar alone, in a project of their own
# whose std holds the listed modules and whose vendor is empty: a module not admitted cannot be loaded, and
# pomar says so. Pomar builds the simulation's program and its tests into C, pruning nothing (POMAR_KEEP_ALL),
# and the C is held to the same lists: every foreign function it declares is named by one. A difference
# between the two readings is a refusal naming both. It covers the native Linux builds darg ships, debug and
# release, and no other target.
LINE_DIRECTIVE = re.compile(r'^#line \d+ "([^"]+)"')
EXTERN_DECLARATION = re.compile(r'^extern [^()]*?(\w+)\(.*?\)(?: TYG_ASM_NAME\("(\w+)"\))?;$')
DEFINITION = re.compile(r'^(?!extern)[A-Za-z_][\w \*]*?\b(\w+)\(.*\) \{$')
NO_TEST = "none-of-the-tests"   # a filter no test matches: the test program is made, and nothing runs


def emitted_c(folder, name):
    """What the C pomar made of one build (folder/name.N.c) declares as foreign (declared by an extern, defined
    in no shard, by the name it links to) and names in #line directives; or why the shards cannot be read.
    Pomar writes shards numbered from 0 without a gap, so a gap or none at all is refused; a missing last shard
    leaves no trace, and the build's exit status, required by the caller, is what guards it."""
    shards = glob.glob(os.path.join(folder, name + ".*.c"))
    numbers = sorted(int(os.path.basename(s)[len(name) + 1 : -2]) for s in shards)
    if not numbers or numbers != list(range(len(numbers))):
        return None, None, f"its shards are numbered {numbers}, and pomar writes them from 0 without a gap" if numbers else "it made no C"
    declared, defined, named = {}, set(), {}
    for path in sorted(shards):
        with open(path, encoding="utf-8", errors="replace") as file:
            for line in file:
                line = line.rstrip("\n")
                if match := LINE_DIRECTIVE.match(line):
                    named.setdefault(match.group(1), os.path.basename(path))
                elif match := EXTERN_DECLARATION.match(line):
                    declared.setdefault(match.group(2) or match.group(1), os.path.basename(path))
                elif match := DEFINITION.match(line):
                    defined.add(match.group(1))
    return {symbol: shard for symbol, shard in declared.items() if symbol not in defined}, named, None


def module_of(relative, project):
    """The module a file of the simulation belongs to, as a project import names it, or None for a test file:
    pomar loads those with the module they test. A file of a folder module (folder/folder.pmr) belongs to the
    folder, which is the module an import names."""
    stem = os.path.splitext(relative)[0]
    if is_test_file(os.path.basename(relative)):
        return None
    folder = os.path.dirname(relative)
    if folder and os.path.isfile(os.path.join(project, folder, os.path.basename(folder) + ".pmr")):
        return folder
    for suffix in OS_SUFFIXES:
        stem = stem.removesuffix("_" + suffix)
    return stem


def stage_program(stage, project, files, physics, entries, std_modules, std):
    """A project of the admitted simulation files alone, in a fresh folder: sim/ and content/, the physics
    modules beside it as the lists place them, a std of the listed modules and an empty vendor, a main that
    imports every module of the two trees, and a stand-in for each library file of the binding (the proof
    against Box3D is mise-tasks/box3d's; the build only has to link)."""
    if os.path.exists(stage):
        shutil.rmtree(stage)   # an error stops the check: a stale folder is not a fresh one
    os.makedirs(stage)
    for module in std_modules:
        for path in module_files(os.path.join(std, module[len("std/") :])):
            target = os.path.join(stage, "std", os.path.relpath(path, std))
            os.makedirs(os.path.dirname(target), exist_ok=True)
            shutil.copyfile(path, target)
    os.makedirs(os.path.join(stage, "vendor"))
    modules = set()
    for path in files:
        if is_protected(path, project):
            relative = os.path.relpath(path, project)
            os.makedirs(os.path.dirname(os.path.join(stage, "src", relative)), exist_ok=True)
            shutil.copyfile(path, os.path.join(stage, "src", relative))
            if module_of(relative, project):
                modules.add(module_of(relative, project))
    for module in physics:
        for path in module_files(os.path.join(project, module)) + test_siblings(os.path.join(project, module)):
            relative = os.path.normpath(os.path.relpath(path, os.path.join(project, PHYSICS_ROOT)))
            os.makedirs(os.path.join(stage, "physics", os.path.dirname(relative)), exist_ok=True)
            shutil.copyfile(path, os.path.join(stage, "physics", relative))
    with open(os.path.join(stage, "src", "main.pmr"), "w", encoding="utf-8") as main:
        main.write("".join(f'import "{module}"\n' for module in sorted(modules)) + "\nfn main() {}\n")
    stubs = os.path.join(stage, "stubs.c")
    with open(stubs, "w", encoding="utf-8") as file:
        file.write("#include <stdlib.h>\n" + "".join(f"void {s}(void) {{ abort(); }}\n" for s in entries["extern"]))
    for library in entries["library"]:
        if library.endswith(".a") and "/" in library:
            os.makedirs(os.path.join(stage, os.path.dirname(library)), exist_ok=True)
            subprocess.run([os.environ.get("CC", "cc"), "-c", stubs, "-o", stubs + ".o"], check=True, capture_output=True)
            subprocess.run(["ar", "rcs", os.path.join(stage, library), stubs + ".o"], check=True, capture_output=True)


def backstop(project, build, pomar, allowed, externs, entries, emitted):
    """The refusals of the backstop: pomar's debug and release builds of the admitted files as one program and
    as their tests, into C, none of it pruned and none of it run (the test filter matches no test). Anything
    but a clean exit and every shard of the C is a refusal."""
    files, _ = project_files(project)
    try:
        stage_program(build, project, files, entries["module"], entries, list(allowed), os.path.join(pomar, "std"))
    except (OSError, subprocess.CalledProcessError) as error:
        return [f"the backstop cannot stage the simulation: {error}"]
    environment = dict(os.environ, POMAR_KEEP_ALL="1", POMAR_STD=os.path.join(build, "std"), POMAR_VENDOR=os.path.join(build, "vendor"))
    refusals = []
    os.makedirs(os.path.join(build, "out"))
    for flavour in ("debug", "release"):
        for kind, command in (("program", ["build", "src"]), ("tests", ["test", "src", "--run", NO_TEST])):
            name = f"{kind}-{flavour}"
            run = subprocess.run(
                [os.path.join(pomar, "bin", "pomar"), *command, *(["--release"] if flavour == "release" else []),
                 "--emit-c", "-o", os.path.join("out", name)],
                cwd=build, env=environment, capture_output=True, text=True, check=False,
            )
            foreign, named, why = emitted_c(os.path.join(build, "out"), name)
            if run.returncode != 0 or why:
                said = (run.stderr.strip() or run.stdout.strip()).splitlines()[:6]
                refusals.append(f"pomar cannot build the simulation's {name}: " + (why or f"exit {run.returncode}") + "".join(f"\n  {line}" for line in said))
                continue
            for path, shard in sorted(named.items()):
                inside = os.path.relpath(os.path.realpath(os.path.join(build, path)), os.path.realpath(build))
                if not inside.startswith(("src" + os.sep, "physics" + os.sep, "std" + os.sep)):
                    refusals.append(f"{path}: pomar's {name} ({shard}) names it, which the lexical check did not admit")
            for symbol, shard in sorted(foreign.items()):
                if symbol not in set(externs) | set(entries["extern"]) | set(emitted):
                    refusals.append(
                        f"{symbol}: pomar's {name} ({shard}) declares it as a foreign function; "
                        "the lexical check read no declaration of it, and no list names it"
                    )
    return refusals


def backstop_in(parent, project, pomar, allowed, externs, entries, emitted):
    """The backstop built in a folder of its own under parent, which no other run shares and which is gone when the
    run ends, whether it passes, fails or is interrupted by a SIGINT or SIGTERM (which exit 128 plus the signal).
    The signals are held back while the folder is made and while it is removed, and let in only for the build,
    so none lands between the two. A folder that cannot be removed is a refusal, or a line on stderr when an
    interruption or an error is already on its way out. The build is staged afresh every run, so nothing a folder
    held would serve the next."""
    os.makedirs(parent, exist_ok=True)
    signals = {signal.SIGINT, signal.SIGTERM}

    def interrupted(number, frame):
        sys.exit(128 + number)

    handlers = {number: signal.signal(number, interrupted) for number in signals}
    refusals = []
    inherited = signal.pthread_sigmask(signal.SIG_BLOCK, signals)
    try:
        build = None
        finished = False
        try:
            build = tempfile.mkdtemp(prefix="backstop-", dir=parent)
            try:
                signal.pthread_sigmask(signal.SIG_UNBLOCK, signals)
                refusals = backstop(project, build, pomar, allowed, externs, entries, emitted)
                finished = True
            finally:
                signal.pthread_sigmask(signal.SIG_BLOCK, signals)
        finally:
            if build:
                try:
                    shutil.rmtree(build)
                except OSError as error:
                    stranded = f"the backstop's folder {build} cannot be removed: {error}"
                    if finished:
                        refusals.append(stranded)
                    else:
                        print(stranded, file=sys.stderr)
    finally:
        # The mask first: a signal held back meanwhile is delivered to the handler it was sent to (the folder is
        # gone by now), not to an inherited SIG_IGN put back before it. A signal the caller blocked stays blocked.
        try:
            signal.pthread_sigmask(signal.SIG_SETMASK, inherited)
        finally:
            for number, handler in handlers.items():
                signal.signal(number, handler)
    return refusals


def fixture_verdict(imported, importer, project):
    """Why importer may not import a fixture, or None. A fixture module (`*_fixture`) builds what a test needs, such
    as a world, and is nothing the shipped program may reach, so only a test or a fixture module imports one. A file
    belongs to the module pomar loads it with, so a `*_fixture.pmr` inside a production folder module is that
    module's, and no fixture's."""
    if imported is None or not os.path.basename(imported).endswith("_fixture"):
        return None
    relative = os.path.relpath(importer, project)
    owner = module_of(relative, project)
    if owner is None or os.path.basename(owner).endswith("_fixture"):
        return None
    return "a fixture is for tests: import it from a _test file or a fixture module"


def verdict(imported, importer, project, allowed, physics):
    """Why the simulation's file importer may not import imported, or None when it may."""
    if imported is None:
        return "write it as a plain one-line \"...\" of letters, digits and _ . / - only, so this check can read it"
    if imported.startswith("std/"):
        return None if imported in allowed else f"{imported} is not a reviewed std module"
    logical, canonical = normal_form(imported, importer, project, physics)
    if logical in physics:
        here = os.path.relpath(importer, project).split(os.sep, 1)[0]
        if here not in PHYSICS_IMPORTERS:
            return f"only {', '.join(PHYSICS_IMPORTERS)}/ may import the physics binding"
        return not_normal(imported, canonical)
    root = logical.split(os.sep, 1)[0]
    if root not in PROTECTED or logical == root:
        return "a simulation module may import only std, sim/, content/ and the listed physics binding"
    if not module_files(os.path.join(project, logical)):
        return f"{logical} is not a module of the project"
    return not_normal(imported, canonical)


def spelling_verdict(imported, importer, project, physics):
    """Why a file outside the simulation may not spell the import imported so, or None when it may. pomar
    caches a module by its normalized path but opens the path as written, and keeps an alias as the source
    path its own relative imports resolve from, so any importer's alias of a module decides what every later
    import of it gets. Every project import therefore stays inside the project and is its own normal form,
    and the physics binding is reached only by the simulation's files."""
    if imported is None:
        return "write it as a plain one-line \"...\" of letters, digits and _ . / - only, so this check can read it"
    if imported.startswith(("std/", "vendor/")):
        if {".", ".."} & set(imported.split("/")):
            return "a library path has no . or .. component"
        return None
    logical, canonical = normal_form(imported, importer, project, physics)
    if logical in physics:
        here = os.path.relpath(importer, project).split(os.sep, 1)[0]
        if here not in PHYSICS_IMPORTERS:
            return f"only {', '.join(PHYSICS_IMPORTERS)}/ may import the physics binding"
    elif logical == ".." or logical.startswith("../"):
        return "a project module lies inside the project folder, the listed physics binding apart"
    return not_normal(imported, canonical)


def is_protected(path, project):
    return os.path.relpath(path, project).split(os.sep, 1)[0] in PROTECTED


def project_files(project):
    """Every .pmr file of the project folder, and every symbolic link in it. pomar follows a link to a module
    wherever it points, where a walk of the folder would not, so the project's files must be its own: a link
    is refused, not followed."""
    files, links = [], []
    for folder, folders, names in os.walk(project):
        links += [os.path.join(folder, name) for name in sorted(folders + names) if os.path.islink(os.path.join(folder, name))]
        folders[:] = sorted(name for name in folders if not os.path.islink(os.path.join(folder, name)))
        files += [
            os.path.join(folder, name)
            for name in sorted(names)
            if name.endswith(".pmr") and not os.path.islink(os.path.join(folder, name))
        ]
    return files, links


def physics_links(project):
    """The symbolic links of the physics project that pomar could follow to a module: a link to a folder or to
    a .pmr file. The Box3D submodule's own sources are not pomar's, and a built library may be a link."""
    root = os.path.normpath(os.path.join(project, PHYSICS_ROOT))
    links = []
    for folder, folders, names in os.walk(root):
        folders[:] = sorted(name for name in folders if (folder, name) != (root, "box3d") and not os.path.islink(os.path.join(folder, name)))
        links += [
            os.path.join(folder, name)
            for name in sorted(os.listdir(folder))
            if os.path.islink(os.path.join(folder, name))
            and (name.endswith(".pmr") or os.path.isdir(os.path.join(folder, name)))
        ]
    return links


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--pomar", required=True, help="the pinned pomar's folder, holding std/ and src/")
    parser.add_argument("--allow", required=True, help="the reviewed std modules and extern functions")
    parser.add_argument("--physics", help="the physics binding the simulation may reach; none when it may reach none")
    parser.add_argument("--build", help="a folder to make the build's own folder in, removed when the check ends, to build the simulation as pomar reads it once the check has passed")
    parser.add_argument("project", help="the pomar project folder (src)")
    args = parser.parse_args()

    allowed, externs, emitted = read_allowed(args.allow)
    std = os.path.join(args.pomar, "std")
    refusals = check_allowed(allowed, externs, args.allow, std, read_prelude(args.pomar))
    physics_entries = {"module": {}, "library": {}, "extern": {}}
    if args.physics:
        physics_entries, why = read_physics(args.physics)
        refusals += why
        refusals += check_physics(physics_entries, args.physics, args.project, allowed)
    physics = physics_entries["module"]
    files, links = project_files(args.project)
    links += physics_links(args.project)
    refusals += [f"{os.path.normpath(link)}: a symbolic link: pomar would open what it points to" for link in links]
    for path in files:
        try:
            toks = read_tokens(path)
        except Unreadable as error:
            refusals.append(f"{path}: cannot read it: {error}")
            continue
        protected = is_protected(path, args.project)
        for imported, line in imports(toks):
            why = (
                verdict(imported, path, args.project, allowed, physics)
                if protected
                else spelling_verdict(imported, path, args.project, physics)
            )
            why = why or fixture_verdict(imported, path, args.project)
            if why:
                written = "an unreadable path" if imported is None else f'"{imported}"'
                refusals.append(f"{path}:{line}: import {written}: {why}")
        if not protected:
            continue
        for kind, value, line in toks:
            if kind in ("word", "directive") and value in FOREIGN:
                refusals.append(f"{path}:{line}: {value}: a simulation module may not reach foreign code")
    if args.build and not refusals:
        refusals += backstop_in(
            args.build, args.project, args.pomar, allowed, externs,
            physics_entries, emitted,
        )
    for refusal in dict.fromkeys(refusals):   # a module's files may repeat one another's refusal
        print(refusal, file=sys.stderr)
    return 1 if refusals else 0


if __name__ == "__main__":
    sys.exit(main())
