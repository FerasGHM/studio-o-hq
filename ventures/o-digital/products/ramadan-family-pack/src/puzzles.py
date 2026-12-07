"""Puzzle generators with built-in verification. Deterministic (seeded)."""
import random
from collections import deque


# ------------------------------------------------------------------ maze
def maze(cols, rows, seed):
    """Perfect maze by recursive backtracker. Returns walls dict and solution path.
    cell walls: set of 'N','S','E','W' still standing."""
    rnd = random.Random(seed)
    walls = {(x, y): {"N", "S", "E", "W"} for x in range(cols) for y in range(rows)}
    seen = {(0, 0)}
    stack = [(0, 0)]
    D = {"N": (0, -1, "S"), "S": (0, 1, "N"), "E": (1, 0, "W"), "W": (-1, 0, "E")}
    while stack:
        x, y = stack[-1]
        nbrs = [(d, x + dx, y + dy, o) for d, (dx, dy, o) in D.items()
                if 0 <= x + dx < cols and 0 <= y + dy < rows and (x + dx, y + dy) not in seen]
        if not nbrs:
            stack.pop()
            continue
        d, nx, ny, o = rnd.choice(nbrs)
        walls[(x, y)].discard(d)
        walls[(nx, ny)].discard(o)
        seen.add((nx, ny))
        stack.append((nx, ny))
    # solve from top-left to bottom-right
    start, goal = (0, 0), (cols - 1, rows - 1)
    prev = {start: None}
    q = deque([start])
    while q:
        c = q.popleft()
        if c == goal:
            break
        for d, (dx, dy, o) in D.items():
            if d not in walls[c]:
                n = (c[0] + dx, c[1] + dy)
                if n not in prev:
                    prev[n] = c
                    q.append(n)
    path = []
    c = goal
    while c:
        path.append(c)
        c = prev[c]
    path.reverse()
    assert path[0] == start and path[-1] == goal
    assert len(seen) == cols * rows  # every cell reachable
    return walls, path


def maze_svg(cols, rows, seed, cell, sw, solution=False, start_art="", goal_art="", color="#24233A", sol_color="#E8705A"):
    walls, path = maze(cols, rows, seed)
    W, H = cols * cell, rows * cell
    m = cell * 1.2
    d = []
    for (x, y), ws in walls.items():
        x0, y0 = x * cell, y * cell
        if "N" in ws and not (x == 0 and y == 0):
            d.append(f"M{x0} {y0}h{cell}")
        if "W" in ws:
            d.append(f"M{x0} {y0}v{cell}")
        if y == rows - 1 and "S" in ws:
            d.append(f"M{x0} {y0+cell}h{cell}")
        if x == cols - 1 and "E" in ws and not (y == rows - 1):
            d.append(f"M{x0+cell} {y0}v{cell}")
    # openings: top-left top wall removed; bottom-right right wall removed
    sol = ""
    if solution:
        pts = " ".join(f"{(x+.5)*cell:.1f},{(y+.5)*cell:.1f}" for x, y in path)
        sol = f'<polyline points="{(0.5*cell):.1f},{-m*0.6:.1f} {pts} {W+m*0.6:.1f},{(rows-.5)*cell:.1f}" fill="none" stroke="{sol_color}" stroke-width="{cell*0.32:.1f}" stroke-linecap="round" stroke-linejoin="round" opacity=".85"/>'
    return (f'<svg viewBox="{-m} {-m} {W+2*m} {H+2*m}" width="100%" height="100%" preserveAspectRatio="xMidYMid meet">'
            f'{sol}<path d="{"".join(d)}" fill="none" stroke="{color}" stroke-width="{sw}" stroke-linecap="round"/>{start_art}{goal_art}</svg>'), path


# ------------------------------------------------------------------ word search
def word_search(words, size, seed, dirs, alphabet, tries=4000):
    """Place words; dirs are (dx,dy). Returns grid, placements. Verifies each word found exactly once."""
    rnd = random.Random(seed)
    for attempt in range(200):
        grid = [[None] * size for _ in range(size)]
        placed = []
        ok = True
        for w in sorted(words, key=len, reverse=True):
            letters = list(w)
            for _ in range(tries):
                dx, dy = rnd.choice(dirs)
                x, y = rnd.randrange(size), rnd.randrange(size)
                ex, ey = x + dx * (len(letters) - 1), y + dy * (len(letters) - 1)
                if not (0 <= ex < size and 0 <= ey < size):
                    continue
                if all(grid[y + dy * i][x + dx * i] in (None, letters[i]) for i in range(len(letters))):
                    for i, ch in enumerate(letters):
                        grid[y + dy * i][x + dx * i] = ch
                    placed.append((w, x, y, dx, dy))
                    break
            else:
                ok = False
                break
        if not ok:
            continue
        for y in range(size):
            for x in range(size):
                if grid[y][x] is None:
                    grid[y][x] = rnd.choice(alphabet)
        # verify: each word appears exactly once in allowed directions
        if all(_count(grid, w, dirs) == 1 for w in words):
            return grid, placed
    raise RuntimeError("could not build word search")


def _count(grid, w, dirs):
    n = len(grid)
    c = 0
    L = list(w)
    for y in range(n):
        for x in range(n):
            for dx, dy in dirs:
                ex, ey = x + dx * (len(L) - 1), y + dy * (len(L) - 1)
                if 0 <= ex < n and 0 <= ey < n and all(grid[y + dy * i][x + dx * i] == L[i] for i in range(len(L))):
                    c += 1
    return c


EN_ALPHA = "ABCDEFGHIJKLMNOPRSTUVWY"
AR_ALPHA = list("ابتثجحخدذرزسشصضطظعغفقكلمنهوي") + ["ة", "ى", "أ", "إ", "آ"]
