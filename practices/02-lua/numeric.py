"""Bindings to the same libcalc used by Lua and Java."""
import ctypes as c
from pathlib import Path
import math
import timeit

lib = c.CDLL(str(Path(__file__).resolve().parent / "build" / "libcalc.so"))
ptr = c.POINTER(c.c_double)
lib.rnd.argtypes, lib.rnd.restype = [c.c_uint32], c.c_uint32
lib.sum.argtypes, lib.sum.restype = [ptr, c.c_size_t, c.c_double], c.c_double
lib.rsqrt.argtypes, lib.rsqrt.restype = [c.c_float], c.c_float
lib.smooth.argtypes, lib.smooth.restype = [ptr, c.c_size_t, c.c_double], c.c_int


def rnd(seed):
    if not 0 < seed <= 0xffffffff:
        raise ValueError("invalid seed")
    return lib.rnd(seed)


def _array(values):
    return (c.c_double * len(values))(*values)


def sum(values, start=0):
    return lib.sum(_array(values), len(values), start)


def rsqrt(x):
    y = lib.rsqrt(x)
    if not math.isfinite(y):
        raise ValueError("expected a positive finite float")
    return y


def smooth(values, alpha):
    a = _array(values)
    if not lib.smooth(a, len(a), alpha):
        raise ValueError("alpha must be in [0,1]")
    return list(a)


def py_smooth(values, alpha):
    out = list(values)
    for i in range(1, len(out)):
        out[i] = alpha*out[i] + (1-alpha)*out[i-1]
    return out


if __name__ == "__main__":
    assert rnd(1) == 270369 and sum([5, 1, -3]) == 3
    assert smooth([10, 14, 8], .5) == [10, 12, 10] and smooth([], .5) == []
    for x in (0.01, 1, 4, 1024, 1e20):
        assert math.isclose(rsqrt(x), 1/math.sqrt(x), rel_tol=.0018)
    for call in (lambda: rsqrt(-1), lambda: smooth([1], -1), lambda: rnd(0)):
        try:
            call()
        except ValueError:
            continue
        raise AssertionError("invalid argument accepted")
    v = [float(i % 41) for i in range(4096)]
    assert smooth(v, .3) == py_smooth(v, .3)
    print("Python OK. Best of 5 repeats, us per full call including conversions")
    for title, count, native, py in [
        ("rsqrt", 50000, lambda: rsqrt(17.25), lambda: 17.25 ** power),
        ("smooth(4096)", 150, lambda: smooth(v, .3), lambda: py_smooth(v, .3)),
    ]:
        power = -0.5  # avoid constant folding
        for label, func in (("ctypes", native), ("python", py)):
            t = min(timeit.repeat(func, number=count, repeat=5))
            print(f"{title} {label}: {1e6*t/count:.3f}")
