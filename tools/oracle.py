"""Independent, literal breadth-first search over both boats and the full FIFO."""
from collections import deque
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
ACTIONS = ".URDL"

def expand(rows):
    assert len(rows) == 7 and all(len(r) == 10 for r in rows)
    cells = "".join(rows)
    def step(p, k, allowed):
        y, x = divmod(p, 10)
        dx, dy = ((0,0), (0,-1), (1,0), (0,1), (-1,0))[k]
        x, y = x+dx, y+dy
        q = y*10+x
        if not (0 <= x < 10 and 0 <= y < 7) or cells[q] not in ".ABXY"+allowed:
            return p
        return q
    def table(color):
        return [[step(p, k, color) for k in range(5)] for p in range(70)]
    return table("a"), table("b"), [cells.index(c) for c in "ABXY"]

def shortest(rows):
    ta, tb, (a, b, x, y) = expand(rows)
    initial = (a,b,0,0,0)
    todo, seen = deque([(initial,"")]), {initial}
    while todo:
        (a,b,i,j,k), prefix = todo.popleft()
        if (a,b) == (x,y):
            return prefix
        for d,c in enumerate(ACTIONS):
            state = (ta[a][d], tb[b][i], j,k,d)
            if state not in seen:
                seen.add(state)
                todo.append((state, prefix+c))
    raise ValueError("unreachable docks")

def solutions():
    lines = (ROOT / "src/game/sectors.txt").read_text(encoding="utf-8").splitlines()
    assert len(lines) % 8 == 0
    for i in range(0, len(lines), 8):
        route = shortest(lines[i+1:i+8])
        print(f"{lines[i]:26s} {len(route):2d} {route}")
        yield route

if __name__ == "__main__":
    result = "".join(r+"\n" for r in solutions())
    golden = ROOT / "src/game/routes.txt"
    if "--write" in sys.argv:
        golden.write_text(result, encoding="utf-8")
    elif result != golden.read_text(encoding="utf-8"):
        sys.exit("Reference routes differ. Review the maps and rerun with --write.")
