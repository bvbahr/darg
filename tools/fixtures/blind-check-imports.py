"""Runs tools/check-imports.py with part of its lexical reading blinded, for mise-tasks/test-check-imports alone: the
fixtures that show the backstop catching what the lexical reading missed. The real mise-tasks/check-imports does not
import or read this file, and has no switch that weakens it.

    blind-check-imports.py foreign,imports -- <the arguments of check-imports.py>

`foreign` stops the lexical reading refusing a foreign function declared by `extern` or `#link`; `imports`
stops it refusing an import.
"""

import importlib.util
import os
import sys

sys.dont_write_bytecode = True
blinded, arguments = sys.argv[1].split(","), sys.argv[3:]
spec = importlib.util.spec_from_file_location("check_imports", os.path.join(os.path.dirname(__file__), "..", "check-imports.py"))
check = importlib.util.module_from_spec(spec)
spec.loader.exec_module(check)
if "foreign" in blinded:
    check.FOREIGN = check.FOREIGN_SOURCES
if "imports" in blinded:
    check.verdict = lambda *_: None
    check.spelling_verdict = lambda *_: None
sys.argv = ["check-imports.py", *arguments]
sys.exit(check.main())
