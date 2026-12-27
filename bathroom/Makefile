PARTS = shell ceiling shelf tub basin toilet radiator
STLS = $(addprefix dollshouse/,$(addsuffix .stl,$(PARTS)))
PLATES = plates/plate_walls.stl plates/plate_furniture.stl

all: $(PLATES)

dollshouse/%.stl: dollshouse.scad
	openscad -D 'part="$*"' -o $@ $<

plates/plate_walls.stl: $(STLS) tools/make_plates.py
	python3 tools/make_plates.py dollshouse plates

plates/plate_furniture.stl: plates/plate_walls.stl

# Slice the plates with Bambu Studio (supports on) and report warnings
check: $(PLATES)
	python3 tools/slice_check.py $(PLATES)

.PHONY: all check
