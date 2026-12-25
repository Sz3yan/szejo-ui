.PHONY: gate gate-checks gate-status hooks test package-check hygiene kit-sync check-kit

ifneq ($(strip $(foreach flag,i n q t,$(findstring $(flag),$(filter-out --% -I%,$(firstword -$(MAKEFLAGS)))))),)
$(error make -i, -n, -q and -t skip or ignore the checks, so this Makefile refuses them)
endif

override SHELL := /bin/sh
override .SHELLFLAGS := -c
override MAKE := make -f Makefile

ifneq ($(firstword $(MAKEFILE_LIST)),Makefile)
$(error run the recipes from Makefile: another makefile was read first)
endif
ifneq ($(strip $(shell find . -maxdepth 1 \( -iname makefile -o -iname gnumakefile \) ! -name Makefile)),)
$(error remove the GNUmakefile or makefile at the repo root: make would read it instead)
endif

override PYTHON := python3
override SZEJO_KIT_REF := 83f4d25644c0d09c4dd1eb9769a277c96a5e6ef7
override SZEJO_TESTS := boundaries.py test_gate_kit.py
override PACKAGE_CHECK := .claude/skills/verify-szejo-ui/scripts/check.mjs
override PACKAGE_CHECK_SHA256 := 8693b9b69eef1a56ea7a72e0ef81e82fd7a9011bb412110899949e9afd9ed97d

override define RUN_TESTS
import sys
import unittest
from pathlib import Path

tests = Path("tests").resolve()
listed = set(sys.argv[1:])
files = sorted(
    path for path in tests.rglob("*")
    if (path.is_symlink() or not path.is_dir())
    and not (path.parent.name == "__pycache__" and path.suffix == ".pyc")
)
unlisted = [path for path in files if path.is_symlink() or path.relative_to(tests).as_posix() not in listed]
for path in unlisted:
    print(f"run-tests: not listed in SZEJO_TESTS: tests/{path.relative_to(tests).as_posix()}")
if unlisted:
    sys.exit(1)


class Counted(unittest.TextTestResult):
    passed = 0

    def addSuccess(self, test):
        super().addSuccess(test)
        self.passed += 1


suite = unittest.defaultTestLoader.discover(str(tests), top_level_dir=str(tests))
result = unittest.TextTestRunner(resultclass=Counted).run(suite)
loaded = {
    Path(module.__file__).resolve()
    for module in list(sys.modules.values())
    if getattr(module, "__file__", None)
}
missed = [path for path in files if path.match("test*.py") and path not in loaded]
for path in missed:
    print(f"run-tests: never loaded: tests/{path.relative_to(tests).as_posix()}")
for test, reason in result.skipped:
    print(f"run-tests: skipped {test.id()}: {reason}")
skipped = len(result.skipped) + len(result.expectedFailures)
failed = len(result.failures) + len(result.unexpectedSuccesses)
errors = len(result.errors)
print(f"run-tests: {result.passed} passed, {skipped} skipped, {failed} failed, {errors} errors")
complete = result.testsRun > 0 and result.passed == result.testsRun
sys.exit(0 if complete and not (skipped or failed or errors or missed) else 1)
endef
export RUN_TESTS

gate-checks: hygiene package-check test
	cmp -s .szejo/environment.json .cursor/environment.json

hygiene:
	$(PYTHON) -I -B scripts/hygiene

package-check:
	test ! -e .npmrc
	echo "$(PACKAGE_CHECK_SHA256)  $(PACKAGE_CHECK)" | { sha256sum -c - || shasum -a 256 -c -; }
	env -u NODE_OPTIONS -u NODE_PATH node $(PACKAGE_CHECK) .

test:
	@$(PYTHON) -I -B -X pycache_prefix=/dev/null/pycache -c "$$RUN_TESTS" $(SZEJO_TESTS)

kit-sync:
	scripts/kit-sync $(SZEJO_KIT_REF)

check-kit:
	scripts/kit-sync $(SZEJO_KIT_REF) --check

gate:
	scripts/gate run

gate-status:
	scripts/gate status

hooks:
	scripts/gate hooks
