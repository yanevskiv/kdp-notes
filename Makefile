.PHONY: all book chapters figures clean

# Output PDF name
OUTPUT = build/kdp-notes.pdf

# Book metadata, LaTeX preamble and pandoc filter
METADATA = metadata.yaml
PREAMBLE = src/preamble.tex
FILTER = tools/listings.lua

# Book sections in reading order; sort -V puts 2.10 after 2.9
SECTIONS = $(shell ls src/sections/*.md | sort -V)

# One PDF per chapter, <number>-kdp-<name>
CHAPTERS = 01-kdp-spinlock 02-kdp-semafori 03-kdp-regioni 04-kdp-monitori \
	05-kdp-sanducici 06-kdp-csp 07-kdp-c-linda 08-kdp-go 09-kdp-randevu 10-kdp-rpc
CHAPTER_PDFS = $(CHAPTERS:%=build/%.pdf)
CHAPTER_TITLE = Konkurentno i distribuirano programiranje

# Chapter number from a chapter PDF's name, 03-kdp-regioni -> 3
chapter_number = $(patsubst 0%,%,$(firstword $(subst -, ,$1)))

# Pandoc options shared by the book and the chapters
PANDOC_FLAGS = \
	--metadata-file=$(METADATA) \
	--include-in-header=$(PREAMBLE) \
	--lua-filter=$(FILTER) \
	--resource-path=src/sections \
	--top-level-division=chapter \
	--pdf-engine=lualatex

# Default target, the book, the chapters and the figures
all: book chapters figures

# Only the book
book: $(OUTPUT)

# Convert Markdown to PDF (LaTeX report class, LuaLaTeX)
$(OUTPUT): $(METADATA) $(PREAMBLE) $(FILTER) $(SECTIONS) $(wildcard src/assets/*)
	@mkdir -p $(@D)
	pandoc $(SECTIONS) $(PANDOC_FLAGS) --output=$@

# Every chapter as its own PDF
chapters: $(CHAPTER_PDFS)

# The number in the PDF's name picks the sections (03-kdp-regioni -> 3.*.md) and
# the chapter counter; the title comes from the chapter's # heading
.SECONDEXPANSION:
$(CHAPTER_PDFS): build/%.pdf: $(METADATA) $(PREAMBLE) $(FILTER) $(wildcard src/assets/*) \
		$$(wildcard src/sections/$$(call chapter_number,$$*).*.md)
	@mkdir -p $(@D)
	sections=$$(printf '%s\n' $(filter src/sections/%,$^) | sort -V); \
	number=$(call chapter_number,$*); \
	name=$$(sed -n 's/^# //p' src/sections/$$number.1_*.md | head -n 1); \
	pandoc $$sections $(PANDOC_FLAGS) \
		--metadata=title:"$(CHAPTER_TITLE) - $$name" \
		--variable=header-includes:"\setcounter{chapter}{$$((number - 1))}" \
		--output=$@

# Render TikZ figures, src/figures/<name>.tex -> build/figures/<name>.png
FIGURES = $(patsubst src/figures/%.tex,build/figures/%.png,$(wildcard src/figures/*.tex))

figures: $(FIGURES)

build/figures/%.png: src/figures/%.tex tools/gen_figure.sh
	@mkdir -p $(@D)
	./tools/gen_figure.sh $< $@

# Clean build files
clean:
	rm -rf build
