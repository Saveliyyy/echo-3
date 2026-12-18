CLANG ?= clang
.PHONY: all check clean
all: sums.html
build/sums.wasm: sums.c
	mkdir -p build
	$(CLANG) --target=wasm32 -std=c99 -O2 -Wall -Wextra -Werror -nostdlib -Wl,--no-entry -Wl,--export=S -Wl,--export=collect $< -o $@
sums.html: page.in build/sums.wasm
	python3 -c 'from pathlib import Path; import base64; Path("sums.html").write_text(Path("page.in").read_text(encoding="utf-8").replace("@MODULE@",base64.b64encode(Path("build/sums.wasm").read_bytes()).decode()),encoding="utf-8")'
check: sums.html
	python3 check.py
	node check.mjs
clean:
	rm -rf build
