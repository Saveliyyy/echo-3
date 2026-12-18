local u = require("utils")
assert(u.rnd(1) == 270369 and u.rnd() == 67634689)
assert(u.hex(-26) == "-0x1a" and u.hex(0) == "0x0")
assert(u.hex(math.mininteger) == "-0x8000000000000000")
assert(u.sum({5, 1, -3}, 7) == 10 and u.sum({}) == 0)
assert(math.abs(u.rsqrt(4) - 0.5) < 0.001)
local a = u.smooth({10, 14, 8}, 0.5)
assert(a[1] == 10 and a[2] == 12 and a[3] == 10)
assert(not pcall(u.smooth, {}, 2) and not pcall(u.rnd, 0))
assert(not pcall(u.files, "missing-directory-77"))
local seen = {}
for path in u.files(".") do seen[path] = true end
assert(seen["check.lua"] and seen["host.c"] and not seen[".."])
for path in u.files(".") do assert(#path > 0); break end
if discriminant then
    assert(discriminant(1, -5, 6) == 1 and discriminant(1, 0, 1) == -4)
    assert(rnd(1) == 270369 and hex(255) == "0xff" and sum({1, 2}) == 3)
end
print("Lua OK: rnd=270369, sum=3, rsqrt(4)~0.5, smooth=10 12 10")
