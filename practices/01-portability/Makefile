CC ?= cc
FLAGS = -std=c99 -Wall -Wextra -Wpedantic -Werror -g
SDL_CFLAGS ?= $(shell pkg-config --cflags sdl2)
SDL_LIBS ?= $(shell pkg-config --libs sdl2)
.PHONY: all check analyze memcheck clean
all: build/bytes build/offsets build/packed build/list build/memory build/gallery
build:
	mkdir -p $@
build/%: %.c | build
	$(CC) $(FLAGS) $< -o $@
build/packed: offsets.c | build
	$(CC) $(FLAGS) -fpack-struct=1 $< -o $@
build/gallery: gallery.c miniui.c winter.c miniui.h winter.h | build
	$(CC) $(FLAGS) $(SDL_CFLAGS) gallery.c miniui.c winter.c -o $@ $(SDL_LIBS)
build/check_ui: check_ui.c miniui.c miniui.h | build
	$(CC) $(FLAGS) $(SDL_CFLAGS) check_ui.c miniui.c -o $@ $(SDL_LIBS)
check: all build/check_ui
	build/check_ui
	SDL_VIDEODRIVER=dummy build/gallery --smoke
	python3 check.py
analyze:
	cppcheck -q --std=c99 --enable=all --inconclusive --suppress=missingIncludeSystem --check-level=exhaustive --error-exitcode=1 bytes.c offsets.c list.c
	clang --analyze -std=c99 -Xanalyzer -analyzer-output=text bytes.c offsets.c list.c
memcheck: build/memory
	valgrind -q --leak-check=full --error-exitcode=42 $<
	@rc=0; valgrind -q --error-exitcode=42 $< --fault 2>build/memcheck.log || rc=$$?; \
	test $$rc -eq 42 && grep "Invalid read of size 1" build/memcheck.log
clean:
	rm -rf build
