// Run the real embedded wasm, not a second JS port of the rules.
import { readFileSync } from "node:fs";
import assert from "node:assert/strict";
import { fileURLToPath } from "node:url";
const read = path => readFileSync(fileURLToPath(new URL("../" + path, import.meta.url)));
const code = read("zig-out/web/Echo-3.html").toString().match(/atob\("([A-Za-z0-9+/=]+)"\)/)[1];
const bytes = Buffer.from(code, "base64");
assert.deepEqual(bytes, read("zig-out/bin/echo.wasm"));
const {instance:{exports:vm}} = await WebAssembly.instantiate(bytes, {});
assert.equal(vm.start(40),0);
assert.equal(vm.start(0),1);
const routes=read("src/game/routes.txt").toString().trim().split(/\r?\n/);
let hash=2166136261, steps=0;
for(const [i,route] of routes.entries()){
  assert.equal(vm.status()&255, i);
  const old=vm.digest();
  assert.equal(vm.send(100),0);
  assert.equal(vm.send(7),8);
  assert(vm.hint()>=0 && vm.hint()<=4);
  for(const time of [0,1,150,0xffff_ffff]) vm.render(time);
  assert.equal(old,vm.digest());
  for(const command of route) {
    const event=vm.send(".URDL".indexOf(command));
    assert(event>0 && event<6);
    hash=Math.imul(hash^vm.digest(),16777619)>>>0;
    steps++;
  }
  assert.equal((vm.status()>>24)&3,1);
  assert.equal(new Uint8Array(vm.memory.buffer,vm.scores(),12)[i],route.length);
  assert.equal(vm.hit(168,207),11);
  vm.send(11);
}
assert.equal((vm.status()>>26)&1,1);
assert.equal(hash,0x2e16b679);
console.log("WASM32",steps,"moves, hash="+hash.toString(16),"campaign completed");
