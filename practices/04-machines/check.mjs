import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
const text = readFileSync("sums.html", "utf8");
const moduleBytes = Buffer.from(text.match(/atob\("([^"]+)"\)/)[1], "base64");
assert.deepEqual(moduleBytes, readFileSync("build/sums.wasm"));
for (const [values, expected] of [[[1,2,3,4,5,6,7,8,9,0,100],45], [[-5,2,0],-3], [[0],0]]) {
  const out=[];
  const {instance:wasmInstance}=await WebAssembly.instantiate(moduleBytes,{
    env:{prompt:()=>{assert.ok(values.length);return values.shift();},alert:x=>out.push(x)}
  });
  assert.equal(wasmInstance.exports.S(10),55);
  assert.equal(wasmInstance.exports.S(65535),2147450880);
  wasmInstance.exports.collect();
  assert.deepEqual(out,[expected]);
}
console.log("Wasm: S(10)=55, collect=45, -3, 0");
