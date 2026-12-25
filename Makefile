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

gate-checks: hygiene package-check test
	.szejo/bin/szejo env check

hygiene:
	$(PYTHON) -I -B scripts/hygiene

package-check:
	env -u NODE_OPTIONS -u NODE_PATH node .claude/skills/verify-szejo-ui/scripts/check.mjs .

test:
	$(PYTHON) -I -B scripts/run-tests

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
