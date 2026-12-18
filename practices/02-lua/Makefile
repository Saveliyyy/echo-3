CC ?= cc
FLAGS = -O2 -std=c99 -Wall -Wextra -Wpedantic -Werror -fPIC
JAVA_HOME ?= $(shell dirname $$(dirname $$(readlink -f $$(command -v javac))))
LINK = -Lbuild -lcalc -Wl,-rpath,'$$ORIGIN'
SDL = $(shell pkg-config --cflags --libs sdl2)
LUA ?= lua5.4
ifdef LUA_SRC
LUA_HEADERS = -I$(LUA_SRC)
SOURCES := $(filter-out lua.c luac.c onelua.c ltests.c,$(notdir $(wildcard $(LUA_SRC)/*.c)))
OBJECTS := $(addprefix build/lua/,$(SOURCES:.c=.o))
STATIC = build/liblua.a
LUA = build/lua54
build/lua/%.o: $(LUA_SRC)/%.c | build
	mkdir -p build/lua
	$(CC) -std=gnu99 -O2 -DLUA_USE_LINUX $(LUA_HEADERS) -c $< -o $@
build/liblua.a: $(OBJECTS)
	$(AR) rcs $@ $^
build/lua54: build/lua/lua.o build/liblua.a
	$(CC) -Wl,-E $^ -lm -ldl -o $@
else
LUA_HEADERS = $(shell pkg-config --cflags lua5.4)
STATIC = $(shell pkg-config --variable=libdir lua5.4)/liblua5.4.a
endif
.DEFAULT_GOAL := all
.PHONY: all check clean
all: build/host build/engine build/utils.so build/libcalcjni.so $(if $(LUA_SRC),build/lua54)
build:
	mkdir -p build
build/libcalc.so: calc.c calc.h | build
	$(CC) $(FLAGS) -shared calc.c -lm -o $@
build/host: host.c utils.c calc.h build/libcalc.so $(STATIC) | build
	$(CC) $(FLAGS) $(LUA_HEADERS) host.c utils.c $(STATIC) $(LINK) -lm -ldl -o $@
build/utils.so: utils.c calc.h build/libcalc.so | build
	$(CC) $(FLAGS) $(LUA_HEADERS) -shared utils.c $(LINK) -o $@
build/engine: engine.c $(STATIC) | build
	$(CC) $(FLAGS) $(LUA_HEADERS) engine.c $(STATIC) $(SDL) -lm -ldl -o $@
build/Calc.h: Calc.java | build
	javac -d build -h build Calc.java
build/libcalcjni.so: bridge.c build/Calc.h calc.h build/libcalc.so
	$(CC) $(FLAGS) -Ibuild -I$(JAVA_HOME)/include -I$(JAVA_HOME)/include/linux -shared bridge.c $(LINK) -o $@
check: all
	build/host
	build/host -d 1 -5 6 | grep 'D = 1'
	build/host check.lua
	LUA_CPATH='./build/?.so;;' $(LUA) check.lua
	SDL_VIDEODRIVER=dummy build/engine square.lua --smoke
	SDL_VIDEODRIVER=dummy build/engine game.lua --smoke
	java -Djava.library.path=build -cp build Calc
	python3 numeric.py
clean:
	rm -rf build
