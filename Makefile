TLA_VERSION ?= v1.8.0
TLA_JAR_URL ?= https://github.com/tlaplus/tlaplus/releases/download/$(TLA_VERSION)/tla2tools.jar
LOCAL_JAR := .tools/tla2tools.jar
TLA2TOOLS_JAR ?= $(LOCAL_JAR)
JAVA ?= java
PDFLATEX ?= pdflatex
MODEL ?= Concurrent
CONFIG ?= $(MODEL).cfg
WORKERS ?= auto
DEADLOCK ?= off
TLC_FLAGS ?=
BUILD_DIR := .build
MODELS := Concurrent ConcurrentMultiple ConcurrentMultiplePluscal

.DEFAULT_GOAL := help
.PHONY: help list-models setup doctor syntax translate check check-all pdf pdf-all clean

help:
	@printf '%s\n' \
	  'make list-models List available models' \
	  'make setup      Check or download the TLA+ tools JAR' \
	  'make doctor     Check Java and the selected JAR (no download)' \
	  'make syntax     Parse and semantically check all modules' \
	  'make translate  Translate PlusCal into .build/' \
	  'make check      Run TLC (MODEL=Concurrent by default)' \
	  'make check-all  Run TLC on all models, even if one fails' \
	  'make pdf        Typeset MODEL into .build/pdf/' \
	  'make pdf-all    Typeset all modules into .build/pdf/' \
	  'make clean      Remove .build/ generated artifacts' \
	  'Variables: TLA2TOOLS_JAR, TLA_VERSION, TLA_JAR_URL, JAVA,' \
	  '           MODEL, CONFIG, WORKERS, DEADLOCK=on|off, TLC_FLAGS, PDFLATEX'

list-models:
	@printf '%s\n' $(MODELS)

setup:
	@if [ ! -f "$(TLA2TOOLS_JAR)" ]; then \
	  if [ "$(TLA2TOOLS_JAR)" != "$(LOCAL_JAR)" ]; then \
	    echo 'TLA2TOOLS_JAR does not exist: $(TLA2TOOLS_JAR)' >&2; exit 1; \
	  fi; \
	  mkdir -p .tools; \
	  tmp=$$(mktemp .tools/tla2tools.jar.XXXXXX) || exit 1; \
	  trap 'rm -f "$$tmp"' EXIT HUP INT TERM; \
	  echo 'Downloading TLA+ tools from $(TLA_JAR_URL)'; \
	  curl -fL '$(TLA_JAR_URL)' -o "$$tmp" && mv "$$tmp" '$(LOCAL_JAR)' || exit 1; \
	fi

doctor:
	@command -v "$(JAVA)" >/dev/null 2>&1 || { echo 'Java not found: $(JAVA)' >&2; exit 1; }
	@"$(JAVA)" -version
	@test -f "$(TLA2TOOLS_JAR)" || { echo 'JAR not found: $(TLA2TOOLS_JAR) (run make setup)' >&2; exit 1; }
	@echo 'TLA+ tools: $(TLA2TOOLS_JAR)'

syntax: setup
	"$(JAVA)" -cp "$(TLA2TOOLS_JAR)" tla2sany.SANY $(addsuffix .tla,$(MODELS))

translate: setup
	@mkdir -p "$(BUILD_DIR)"
	cp ConcurrentMultiplePluscal.tla "$(BUILD_DIR)/ConcurrentMultiplePluscal.tla"
	"$(JAVA)" -cp "$(TLA2TOOLS_JAR)" pcal.trans -nocfg "$(BUILD_DIR)/ConcurrentMultiplePluscal.tla"

check: setup
	@case '$(DEADLOCK)' in on|off) ;; *) echo 'DEADLOCK must be on or off' >&2; exit 1;; esac
	@test -f "$(MODEL).tla" || { echo 'Module not found: $(MODEL).tla' >&2; exit 1; }
	@test -f "$(CONFIG)" || { echo 'Configuration not found: $(CONFIG)' >&2; exit 1; }
	@mkdir -p "$(BUILD_DIR)/$(MODEL)"
	@cp "$(MODEL).tla" "$(BUILD_DIR)/$(MODEL)/$(MODEL).tla"
	@if [ '$(MODEL)' = ConcurrentMultiplePluscal ]; then \
	  "$(JAVA)" -cp "$(TLA2TOOLS_JAR)" pcal.trans -nocfg "$(BUILD_DIR)/$(MODEL)/$(MODEL).tla" || exit $$?; \
	fi
	"$(JAVA)" -XX:+UseParallelGC -cp "$(TLA2TOOLS_JAR)" tlc2.TLC -workers $(WORKERS) $(if $(filter off,$(DEADLOCK)),-deadlock,) $(TLC_FLAGS) -metadir "$(BUILD_DIR)/$(MODEL)/states" -config "$(CONFIG)" "$(BUILD_DIR)/$(MODEL)/$(MODEL).tla"

check-all:
	@status=0; for model in $(MODELS); do \
	  echo "=== $$model ==="; \
	  $(MAKE) --no-print-directory check MODEL="$$model" CONFIG="$$model.cfg" || status=1; \
	done; exit $$status

pdf: setup
	@command -v "$(PDFLATEX)" >/dev/null 2>&1 || { echo 'PDF LaTeX not found: $(PDFLATEX) (install a TeX distribution)' >&2; exit 1; }
	@test -f "$(MODEL).tla" || { echo 'Module not found: $(MODEL).tla' >&2; exit 1; }
	@mkdir -p "$(BUILD_DIR)/pdf"
	@cp "$(MODEL).tla" "$(BUILD_DIR)/pdf/$(MODEL).tla"
	@rm -f "$(BUILD_DIR)/pdf/$(MODEL).pdf"
	@jar=$$(cd "$$(dirname "$(TLA2TOOLS_JAR)")" && pwd)/$$(basename "$(TLA2TOOLS_JAR)"); \
	  cd "$(BUILD_DIR)/pdf" && "$(JAVA)" -cp "$$jar" tla2tex.TLA \
	  -latexCommand '$(PDFLATEX) -interaction=nonstopmode -halt-on-error' \
	  -latexOutputExt pdf "$(MODEL).tla" && test -s "$(MODEL).pdf"
	@echo 'PDF: $(BUILD_DIR)/pdf/$(MODEL).pdf'

pdf-all:
	@status=0; for model in $(MODELS); do \
	  echo "=== $$model ==="; \
	  $(MAKE) --no-print-directory pdf MODEL="$$model" || status=1; \
	done; exit $$status

clean:
	rm -rf "$(BUILD_DIR)"