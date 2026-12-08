"""Vector art for the Ramadan pack. Every function returns SVG markup (strings).

All geometry is computed, so patterns are exact and every page shares one visual system.
"""
import math

# ---------------------------------------------------------------- palette
NIGHT = "#1E2A5A"
NIGHT2 = "#2C3B78"
GOLD = "#F2B33D"
GOLD_DK = "#D9921C"
CORAL = "#E8705A"
TEAL = "#2E9C93"
MINT = "#BFE6DF"
CREAM = "#FFF8EC"
SAND = "#F7E7C9"
INK = "#24233A"
ROSE = "#F6C9BD"
SKY = "#DDE4FA"


def f(x):
    return f"{x:.2f}".rstrip("0").rstrip(".")


# ---------------------------------------------------------------- geometry helpers
def _sub(a, b):
    return (a[0] - b[0], a[1] - b[1])


def _rot(v, ang):
    c, s = math.cos(ang), math.sin(ang)
    return (v[0] * c - v[1] * s, v[0] * s + v[1] * c)


def _norm(v):
    l = math.hypot(*v)
    return (v[0] / l, v[1] / l)


def _intersect(p, d, q, e):
    """Intersection of rays p + t d and q + u e."""
    den = d[0] * e[1] - d[1] * e[0]
    if abs(den) < 1e-9:
        return None
    t = ((q[0] - p[0]) * e[1] - (q[1] - p[1]) * e[0]) / den
    return (p[0] + t * d[0], p[1] + t * d[1])


def hankin(poly, theta_deg):
    """Hankin's polygons-in-contact method. poly is a list of vertices in screen
    coordinates (y down), any orientation. Returns list of segments."""
    # make orientation consistent: we want interior on the right of each edge in
    # screen coords -> use signed area
    area = 0
    n = len(poly)
    for i in range(n):
        x1, y1 = poly[i]
        x2, y2 = poly[(i + 1) % n]
        area += x1 * y2 - x2 * y1
    if area < 0:
        poly = poly[::-1]
    # with area > 0 in y-down coordinates, polygon is clockwise on screen; the
    # interior is to the right of each edge direction, i.e. rotate +90 (y-down).
    th = math.radians(theta_deg)
    segs = []
    for i in range(n):
        a, b, c = poly[i], poly[(i + 1) % n], poly[(i + 2) % n]
        m1 = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        m2 = ((b[0] + c[0]) / 2, (b[1] + c[1]) / 2)
        d1 = _norm(_sub(b, a))
        d2 = _norm(_sub(b, c))
        r1 = _rot(d1, th)      # rotate toward interior
        r2 = _rot(d2, -th)
        p = _intersect(m1, r1, m2, r2)
        if p is None:
            continue
        segs.append((m1, p))
        segs.append((p, m2))
    return segs


def regular_polygon(cx, cy, r, n, rot=0.0):
    return [(cx + r * math.cos(rot + 2 * math.pi * k / n), cy + r * math.sin(rot + 2 * math.pi * k / n)) for k in range(n)]


def tiling_488(w, h, L):
    """Truncated square tiling (octagons + squares) covering w x h, octagon side L."""
    s = L * (1 + math.sqrt(2))  # octagon width / grid spacing
    R = L / (2 * math.sin(math.pi / 8))
    polys = []
    nx, ny = int(w / s) + 3, int(h / s) + 3
    for i in range(-1, nx):
        for j in range(-1, ny):
            cx, cy = i * s, j * s
            polys.append(regular_polygon(cx, cy, R, 8, math.pi / 8))
            # square at the corner between four octagons
            polys.append(regular_polygon(cx + s / 2, cy + s / 2, L / math.sqrt(2), 4, math.pi / 4 + 0))
    return polys


def tiling_hex(w, h, r):
    polys = []
    dx = math.sqrt(3) * r
    dy = 1.5 * r
    nx, ny = int(w / dx) + 3, int(h / dy) + 3
    for j in range(-1, ny):
        for i in range(-1, nx):
            cx = i * dx + (dx / 2 if j % 2 else 0)
            cy = j * dy
            polys.append(regular_polygon(cx, cy, r, 6, math.pi / 6))
    return polys


def tiling_square(w, h, s):
    polys = []
    for i in range(-1, int(w / s) + 2):
        for j in range(-1, int(h / s) + 2):
            x, y = i * s, j * s
            polys.append([(x, y), (x + s, y), (x + s, y + s), (x, y + s)])
    return polys


def segs_path(segs):
    # dedupe segments (shared edges produce duplicates)
    seen = set()
    out = []
    for a, b in segs:
        key = tuple(sorted([(round(a[0], 2), round(a[1], 2)), (round(b[0], 2), round(b[1], 2))]))
        if key in seen:
            continue
        seen.add(key)
        out.append(f"M{f(a[0])} {f(a[1])}L{f(b[0])} {f(b[1])}")
    return "".join(out)


def pattern_path(kind, w, h, scale, theta=None):
    if kind == "star8":
        polys = tiling_488(w, h, scale)
        th = theta or 67.5
    elif kind == "star6":
        polys = tiling_hex(w, h, scale)
        th = theta or 60
    elif kind == "diamond":
        polys = tiling_square(w, h, scale)
        th = theta or 45
    elif kind == "star8sq":
        polys = tiling_square(w, h, scale)
        th = theta or 67.5
    else:
        raise ValueError(kind)
    segs = []
    for p in polys:
        segs += hankin(p, th)
    return segs_path(segs)


def pattern_svg(kind, w, h, scale, stroke=INK, sw=1.0, bg=None, theta=None, opacity=1.0, clip_id=None):
    d = pattern_path(kind, w, h, scale, theta)
    bgr = f'<rect width="{f(w)}" height="{f(h)}" fill="{bg}"/>' if bg else ""
    return (
        f'<svg viewBox="0 0 {f(w)} {f(h)}" width="100%" height="100%" preserveAspectRatio="xMidYMid slice" xmlns="http://www.w3.org/2000/svg">'
        f'{bgr}<path d="{d}" fill="none" stroke="{stroke}" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round" opacity="{opacity}"/></svg>'
    )


# ---------------------------------------------------------------- motifs (return <g> content in a local box)
def star8(cx, cy, r, fill=GOLD, stroke="none", sw=0, inner=0.0):
    """8-point star (two overlapping squares, the Khatam). inner>0 adds a ring."""
    pts = []
    ri = r * math.cos(math.pi / 4) / math.cos(math.pi / 8) * 0.92
    for k in range(16):
        rr = r if k % 2 == 0 else ri
        a = -math.pi / 2 + k * math.pi / 8
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    d = "M" + "L".join(f"{f(x)} {f(y)}" for x, y in pts) + "Z"
    s = f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round"/>'
    if inner:
        s += f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(r*inner)}" fill="none" stroke="{stroke}" stroke-width="{sw}"/>'
    return s


def sparkle(cx, cy, r, fill=GOLD):
    k = r * 0.22
    d = (f"M{f(cx)} {f(cy-r)}Q{f(cx+k)} {f(cy-k)} {f(cx+r)} {f(cy)}Q{f(cx+k)} {f(cy+k)} {f(cx)} {f(cy+r)}"
         f"Q{f(cx-k)} {f(cy+k)} {f(cx-r)} {f(cy)}Q{f(cx-k)} {f(cy-k)} {f(cx)} {f(cy-r)}Z")
    return f'<path d="{d}" fill="{fill}"/>'


def crescent(cx, cy, r, fill=GOLD, stroke="none", sw=0, tilt=-25):
    """Crescent opening to the right, made of two circles."""
    off = r * 0.42
    r2 = r * 0.86
    # compute intersection points of circle (cx,cy,r) and (cx+off', cy-..., r2)
    a = math.radians(tilt)
    ox, oy = cx + off * math.cos(a), cy + off * math.sin(a)
    dx, dy = ox - cx, oy - cy
    d = math.hypot(dx, dy)
    aa = (r * r - r2 * r2 + d * d) / (2 * d)
    hh = math.sqrt(max(r * r - aa * aa, 0))
    px, py = cx + aa * dx / d, cy + aa * dy / d
    p1 = (px + hh * dy / d, py - hh * dx / d)
    p2 = (px - hh * dy / d, py + hh * dx / d)
    path = (f"M{f(p1[0])} {f(p1[1])}A{f(r)} {f(r)} 0 1 0 {f(p2[0])} {f(p2[1])}"
            f"A{f(r2)} {f(r2)} 0 1 1 {f(p1[0])} {f(p1[1])}Z")
    return f'<path d="{path}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round"/>'


def lantern(cx, top, h, body=GOLD, frame=NIGHT, glass=CREAM, glow=True, line=False, sw=None, detail=True):
    """A fanoos. cx = centre x, top = y of hanging ring, h = total height.
    line=True gives colouring-book line art."""
    u = h / 100.0
    sw = sw if sw is not None else (1.6 * u if line else 1.1 * u)
    st = INK if line else frame
    fb = "#fff" if line else body
    fg = "#fff" if line else glass
    ff = "#fff" if line else frame
    g = []
    y = top
    # ring
    g.append(f'<circle cx="{f(cx)}" cy="{f(y+3*u)}" r="{f(3*u)}" fill="none" stroke="{st}" stroke-width="{f(sw)}"/>')
    # finial and cap (dome)
    g.append(f'<path d="M{f(cx-2*u)} {f(y+6*u)}L{f(cx+2*u)} {f(y+6*u)}L{f(cx+3*u)} {f(y+10*u)}L{f(cx-3*u)} {f(y+10*u)}Z" fill="{ff}" stroke="{st}" stroke-width="{f(sw)}" stroke-linejoin="round"/>')
    g.append(f'<path d="M{f(cx-16*u)} {f(y+24*u)}Q{f(cx-14*u)} {f(y+10*u)} {f(cx)} {f(y+10*u)}Q{f(cx+14*u)} {f(y+10*u)} {f(cx+16*u)} {f(y+24*u)}Z" fill="{fb}" stroke="{st}" stroke-width="{f(sw)}" stroke-linejoin="round"/>')
    # cap band
    g.append(f'<rect x="{f(cx-20*u)}" y="{f(y+24*u)}" width="{f(40*u)}" height="{f(5*u)}" rx="{f(1.5*u)}" fill="{ff}" stroke="{st}" stroke-width="{f(sw)}"/>')
    # body: flared hexagonal profile
    bt, bm, bb = y + 29 * u, y + 52 * u, y + 80 * u
    body_path = (f"M{f(cx-15*u)} {f(bt)}L{f(cx+15*u)} {f(bt)}L{f(cx+22*u)} {f(bm)}L{f(cx+14*u)} {f(bb)}"
                 f"L{f(cx-14*u)} {f(bb)}L{f(cx-22*u)} {f(bm)}Z")
    if glow and not line:
        g.insert(0, f'<circle cx="{f(cx)}" cy="{f(bm)}" r="{f(42*u)}" fill="{GOLD}" opacity="0.16"/>'
                    f'<circle cx="{f(cx)}" cy="{f(bm)}" r="{f(30*u)}" fill="{GOLD}" opacity="0.2"/>')
    g.append(f'<path d="{body_path}" fill="{fb}" stroke="{st}" stroke-width="{f(sw)}" stroke-linejoin="round"/>')
    # three window panes (front view of hexagon): centre + two side
    def pane(x0, x1, x2, x3, yt, ym, yb):
        # quadrilateral pane with pointed-arch top
        return (f"M{f(x0)} {f(ym)}L{f(x1)} {f(yb)}L{f(x2)} {f(yb)}L{f(x3)} {f(ym)}"
                f"Q{f(x3)} {f(yt+4*u)} {f((x0+x3)/2)} {f(yt)}Q{f(x0)} {f(yt+4*u)} {f(x0)} {f(ym)}Z")
    panes = [
        pane(cx - 7 * u, cx - 6 * u, cx + 6 * u, cx + 7 * u, bt + 4 * u, bm, bb - 4 * u),
        pane(cx - 18 * u, cx - 12 * u, cx - 9 * u, cx - 10 * u, bt + 7 * u, bm, bb - 4 * u),
        pane(cx + 10 * u, cx + 9 * u, cx + 12 * u, cx + 18 * u, bt + 7 * u, bm, bb - 4 * u),
    ]
    for p in panes:
        g.append(f'<path d="{p}" fill="{fg}" stroke="{st}" stroke-width="{f(sw*0.9)}" stroke-linejoin="round"/>')
    if detail:
        # small 8-point star in the centre pane
        g.append(star8(cx, bm + 2 * u, 4.2 * u, fill=("#fff" if line else GOLD), stroke=st, sw=sw * 0.7))
        # candle glow dots in side panes
        for sx in (-12.5, 12.5):
            g.append(f'<circle cx="{f(cx+sx*u)}" cy="{f(bm+3*u)}" r="{f(1.6*u)}" fill="{("#fff" if line else GOLD)}" stroke="{st}" stroke-width="{f(sw*0.6)}"/>')
    # bottom band and base
    g.append(f'<rect x="{f(cx-17*u)}" y="{f(bb)}" width="{f(34*u)}" height="{f(5*u)}" rx="{f(1.5*u)}" fill="{ff}" stroke="{st}" stroke-width="{f(sw)}"/>')
    g.append(f'<path d="M{f(cx-11*u)} {f(bb+5*u)}L{f(cx+11*u)} {f(bb+5*u)}L{f(cx+6*u)} {f(bb+11*u)}L{f(cx-6*u)} {f(bb+11*u)}Z" fill="{fb}" stroke="{st}" stroke-width="{f(sw)}" stroke-linejoin="round"/>')
    g.append(f'<path d="M{f(cx-3*u)} {f(bb+11*u)}L{f(cx+3*u)} {f(bb+11*u)}L{f(cx)} {f(bb+18*u)}Z" fill="{ff}" stroke="{st}" stroke-width="{f(sw)}" stroke-linejoin="round"/>')
    return "".join(g)


def mosque(x, base, w, h, fill=NIGHT2, line=False, sw=1.2, win=GOLD):
    """Mosque silhouette sitting on y=base, spanning x..x+w, height h (minaret tip)."""
    st = INK if line else "none"
    fl = "#fff" if line else fill
    u = w / 200.0
    g = []
    def r(x0, y0, ww, hh, rx=0):
        g.append(f'<rect x="{f(x0)}" y="{f(y0)}" width="{f(ww)}" height="{f(hh)}" rx="{f(rx)}" fill="{fl}" stroke="{st}" stroke-width="{f(sw)}"/>')
    def dome(cxd, yb, rw, rh):
        # onion dome
        g.append(f'<path d="M{f(cxd-rw)} {f(yb)}C{f(cxd-rw)} {f(yb-rh*0.7)} {f(cxd-rw*0.2)} {f(yb-rh*0.75)} {f(cxd)} {f(yb-rh)}'
                 f'C{f(cxd+rw*0.2)} {f(yb-rh*0.75)} {f(cxd+rw)} {f(yb-rh*0.7)} {f(cxd+rw)} {f(yb)}Z" fill="{fl}" stroke="{st}" stroke-width="{f(sw)}" stroke-linejoin="round"/>')
        g.append(f'<line x1="{f(cxd)}" y1="{f(yb-rh)}" x2="{f(cxd)}" y2="{f(yb-rh-6*u)}" stroke="{INK if line else fill}" stroke-width="{f(max(sw,1.2*u))}"/>')
        g.append(crescent(cxd, yb - rh - 9 * u, 3 * u, fill=("#fff" if line else fill), stroke=st, sw=sw * 0.7))
    def minaret(mx, top):
        mw = 12 * u
        r(mx - mw / 2, top + 14 * u, mw, base - top - 14 * u)
        r(mx - mw / 2 - 3 * u, top + 26 * u, mw + 6 * u, 3 * u, 1 * u)
        r(mx - mw / 2 - 3 * u, top + 60 * u, mw + 6 * u, 3 * u, 1 * u)
        g.append(f'<path d="M{f(mx-mw/2)} {f(top+14*u)}L{f(mx)} {f(top)}L{f(mx+mw/2)} {f(top+14*u)}Z" fill="{fl}" stroke="{st}" stroke-width="{f(sw)}" stroke-linejoin="round"/>')
        g.append(crescent(mx, top - 4 * u, 3 * u, fill=("#fff" if line else fill), stroke=st, sw=sw * 0.7))
    top = base - h
    minaret(x + 18 * u, top + 8 * u)
    minaret(x + w - 18 * u, top + 8 * u)
    # main hall
    r(x + 32 * u, base - 62 * u, w - 64 * u, 62 * u)
    dome(x + w / 2, base - 62 * u, 46 * u, 58 * u)
    dome(x + 56 * u, base - 62 * u, 18 * u, 24 * u)
    dome(x + w - 56 * u, base - 62 * u, 18 * u, 24 * u)
    # windows / door (arches)
    def arch(ax, yb, aw, ah, col):
        g.append(f'<path d="M{f(ax-aw/2)} {f(yb)}L{f(ax-aw/2)} {f(yb-ah+aw/2)}Q{f(ax-aw/2)} {f(yb-ah)} {f(ax)} {f(yb-ah)}Q{f(ax+aw/2)} {f(yb-ah)} {f(ax+aw/2)} {f(yb-ah+aw/2)}L{f(ax+aw/2)} {f(yb)}Z"'
                 f' fill="{col}" stroke="{st}" stroke-width="{f(sw)}" stroke-linejoin="round"/>')
    wc = "#fff" if line else win
    arch(x + w / 2, base, 22 * u, 38 * u, wc)
    for dx in (-48, -30, 30, 48):
        arch(x + w / 2 + dx * u, base - 14 * u, 9 * u, 22 * u, wc)
    return "".join(g)


def dates_bowl(cx, cy, w, line=True, sw=1.6):
    u = w / 100
    st = INK
    fl = "#fff" if line else SAND
    df = "#fff" if line else "#8B4A2B"
    g = []
    # dates (ovals) piled
    pos = [(-26, -6, -20), (-8, -10, 10), (10, -8, -15), (28, -4, 25), (-16, -22, 30), (4, -26, -10), (20, -20, 15), (-2, -40, 5)]
    for dx, dy, rot in pos:
        g.append(f'<ellipse cx="{f(cx+dx*u)}" cy="{f(cy+dy*u)}" rx="{f(11*u)}" ry="{f(6.5*u)}" transform="rotate({rot} {f(cx+dx*u)} {f(cy+dy*u)})" fill="{df}" stroke="{st}" stroke-width="{f(sw)}"/>')
        g.append(f'<path d="M{f(cx+(dx-5)*u)} {f(cy+(dy-1)*u)}Q{f(cx+dx*u)} {f(cy+(dy-3.5)*u)} {f(cx+(dx+5)*u)} {f(cy+(dy-1)*u)}" fill="none" stroke="{st}" stroke-width="{f(sw*0.6)}" transform="rotate({rot} {f(cx+dx*u)} {f(cy+dy*u)})" stroke-linecap="round"/>')
    # bowl
    g.append(f'<path d="M{f(cx-48*u)} {f(cy)}L{f(cx+48*u)} {f(cy)}Q{f(cx+46*u)} {f(cy+34*u)} {f(cx)} {f(cy+36*u)}Q{f(cx-46*u)} {f(cy+34*u)} {f(cx-48*u)} {f(cy)}Z" fill="{fl}" stroke="{st}" stroke-width="{f(sw)}" stroke-linejoin="round"/>')
    g.append(f'<rect x="{f(cx-18*u)}" y="{f(cy+35*u)}" width="{f(36*u)}" height="{f(7*u)}" rx="{f(2*u)}" fill="{fl}" stroke="{st}" stroke-width="{f(sw)}"/>')
    # band of small diamonds on the bowl
    for k in range(-3, 4):
        x0 = cx + k * 12 * u
        g.append(f'<path d="M{f(x0)} {f(cy+8*u)}L{f(x0+4*u)} {f(cy+13*u)}L{f(x0)} {f(cy+18*u)}L{f(x0-4*u)} {f(cy+13*u)}Z" fill="{fl}" stroke="{st}" stroke-width="{f(sw*0.7)}"/>')
    return "".join(g)


def rosette(cx, cy, R, sw=1.6, line=True, colors=None):
    """Concentric star rosette for colouring: {16/5}, {8/3} star polygons with rings."""
    g = []
    st = INK
    def star_poly(n, k, r, rot=-math.pi / 2):
        pts = [(cx + r * math.cos(rot + 2 * math.pi * i / n), cy + r * math.sin(rot + 2 * math.pi * i / n)) for i in range(n)]
        d = ""
        visited = set()
        for start in range(math.gcd(n, k)):
            i = start
            d += f"M{f(pts[i][0])} {f(pts[i][1])}"
            while True:
                i = (i + k) % n
                d += f"L{f(pts[i][0])} {f(pts[i][1])}"
                if i == start:
                    break
        return d
    g.append(f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(R)}" fill="none" stroke="{st}" stroke-width="{f(sw)}"/>')
    g.append(f'<path d="{star_poly(12, 5, R)}" fill="none" stroke="{st}" stroke-width="{f(sw)}" stroke-linejoin="round"/>')
    g.append(f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(R*0.5)}" fill="#fff" stroke="{st}" stroke-width="{f(sw)}"/>')
    g.append(f'<path d="{star_poly(8, 3, R*0.5, -math.pi/2 + math.pi/8)}" fill="none" stroke="{st}" stroke-width="{f(sw)}" stroke-linejoin="round"/>')
    g.append(f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(R*0.16)}" fill="#fff" stroke="{st}" stroke-width="{f(sw)}"/>')
    # outer petals
    for i in range(12):
        a = -math.pi / 2 + 2 * math.pi * i / 12 + math.pi / 12
        px, py = cx + R * 1.14 * math.cos(a), cy + R * 1.14 * math.sin(a)
        g.append(f'<circle cx="{f(px)}" cy="{f(py)}" r="{f(R*0.1)}" fill="none" stroke="{st}" stroke-width="{f(sw)}"/>')
    return "".join(g)


# ---------------------------------------------------------------- icons (24x24 line icons, rounded)
ICONS = {
    "heart": '<path d="M12 20s-7-4.4-7-10a4 4 0 0 1 7-2.6A4 4 0 0 1 19 10c0 5.6-7 10-7 10z"/>',
    "book": '<path d="M4 5.5C6.5 4.5 9.5 4.5 12 6c2.5-1.5 5.5-1.5 8-.5v13c-2.5-1-5.5-1-8 .5-2.5-1.5-5.5-1.5-8-.5z"/><path d="M12 6v13.5"/>',
    "cup": '<path d="M5 8h11v5a5 5 0 0 1-5 5h-1a5 5 0 0 1-5-5z"/><path d="M16 9.5h1.5a2.5 2.5 0 0 1 0 5H16"/><path d="M8 3.5c0 1 1 1 1 2M11 3.5c0 1 1 1 1 2"/>',
    "plate": '<circle cx="12" cy="13" r="7"/><circle cx="12" cy="13" r="3.8"/><path d="M3 4v5M5 4v5M3 9a1 1 0 0 0 2 0M4 9v11M20 4c-1.5 1-2 3-2 6h2v10"/>',
    "plant": '<path d="M12 21v-8"/><path d="M12 13c0-4 3-6 7-6 0 4-3 6-7 6z"/><path d="M12 15c0-3-2.5-5-6-5 0 3 2.5 5 6 5z"/><path d="M8 21h8"/>',
    "house": '<path d="M4 11l8-7 8 7"/><path d="M6 9.5V20h12V9.5"/><path d="M10 20v-5h4v5"/>',
    "smile": '<circle cx="12" cy="12" r="8.5"/><path d="M8.5 14a4.5 4.5 0 0 0 7 0"/><path d="M9 9.5h.01M15 9.5h.01"/>',
    "star": '<path d="M12 3.5l2.6 5.3 5.9.9-4.3 4.1 1 5.8L12 16.9l-5.2 2.7 1-5.8L3.5 9.7l5.9-.9z"/>',
    "phone": '<rect x="7" y="3" width="10" height="18" rx="2.5"/><path d="M11 18h2"/>',
    "broom": '<path d="M15 3l-4 9"/><path d="M8 11.5l6 2.7-2.3 6.8c-2.5.5-5.5-.8-7.2-3.2z"/><path d="M7 15.5l3 1.4M6 18l3 1.3"/>',
    "coin": '<circle cx="12" cy="12" r="8"/><circle cx="12" cy="12" r="5"/><path d="M12 9.5v5"/>',
    "gift": '<rect x="4" y="9" width="16" height="11" rx="1.5"/><path d="M3 9h18M12 9v11"/><path d="M12 9c-1-3-5-4-5-1.5S11 9 12 9zM12 9c1-3 5-4 5-1.5S13 9 12 9z"/>',
    "sun": '<circle cx="12" cy="12" r="4"/><path d="M12 2.5v2.5M12 19v2.5M2.5 12H5M19 12h2.5M5.3 5.3l1.8 1.8M16.9 16.9l1.8 1.8M5.3 18.7l1.8-1.8M16.9 7.1l1.8-1.8"/>',
    "moon": '<path d="M19 14.5A7.5 7.5 0 0 1 9.5 5a7.5 7.5 0 1 0 9.5 9.5z"/>',
    "hands": '<path d="M7 12V6.5a1.5 1.5 0 0 1 3 0V11"/><path d="M10 10V5a1.5 1.5 0 0 1 3 0v6"/><path d="M13 10.5V6.5a1.5 1.5 0 0 1 3 0V13c0 4-2.5 7-6 7-2.5 0-4-1.3-5.5-3.5L3 13.5a1.5 1.5 0 0 1 2.5-1.6L7 14"/>',
    "envelope": '<rect x="3.5" y="6" width="17" height="12" rx="1.5"/><path d="M3.5 7l8.5 6 8.5-6"/>',
    "pencil": '<path d="M4 20l1-4.5L15.5 5a2 2 0 0 1 3 3L8 18.5z"/><path d="M14 6.5l3 3"/>',
    "people": '<circle cx="8.5" cy="8" r="3"/><circle cx="16.5" cy="9" r="2.5"/><path d="M3 20c0-3.5 2.5-6 5.5-6s5.5 2.5 5.5 6"/><path d="M14.5 14.5c.6-.3 1.3-.5 2-.5 2.5 0 4.5 2 4.5 5"/>',
    "drop": '<path d="M12 3.5s6 6.5 6 10.5a6 6 0 0 1-12 0c0-4 6-10.5 6-10.5z"/>',
    "shoe": '<path d="M3 16.5V9h4l2 3h4.5c3 0 7.5 1.5 7.5 4.5v1H3z"/><path d="M3 15h18"/>',
    "bird": '<path d="M4 14c3 0 5-2 6-5 1.5-3 6-3 7 0l3 .5-2.5 1.5c0 5-4 8-9 8-2 0-4-1-4.5-5z"/><path d="M14.5 8.5h.01"/>',
    "mosque": '<path d="M5 20V12h14v8"/><path d="M7.5 12c0-3 2-4.5 4.5-6.5 2.5 2 4.5 3.5 4.5 6.5"/><path d="M12 5.5V3"/><path d="M10.5 20v-3a1.5 1.5 0 0 1 3 0v3"/><path d="M3 20h18M3 20V9M21 20V9"/>',
    "lantern": '<path d="M12 2.5v2"/><path d="M9 4.5h6l1 3H8z"/><path d="M8 7.5h8l2 5-2 5H8l-2-5z"/><path d="M9 17.5h6l-1 2.5h-4z"/><path d="M12 9.5v6"/>',
    "dates": '<path d="M8 5.5c2.4-.2 4.2 3 4.3 6.9.1 4-1.5 7-3.8 7.2S4.2 16.6 4.1 12.6 5.6 5.7 8 5.5z"/><path d="M6.9 8.6c.5 2.3.5 4.8 0 7.2"/><path d="M8 5.5l.6-2"/><path d="M16.3 6c2.4 0 4 3 4 6.8s-1.6 6.8-4 6.8-4-3-4-6.8S13.9 6 16.3 6z"/><path d="M15.3 9.1c.5 2.2.5 4.5 0 6.8"/><path d="M16.3 6l-.4-2"/>',
    "clock": '<circle cx="12" cy="12" r="8.5"/><path d="M12 7v5l3.5 2"/>',
    "check": '<path d="M5 12.5l4.5 4.5L19 7.5"/>',
    "bin": '<path d="M4.5 6.5h15"/><path d="M9.5 6.5V4.5h5v2"/><path d="M6.5 6.5l1 13.5h9l1-13.5"/><path d="M10 10v6.5M14 10v6.5"/>',
    "blocks": '<rect x="3.5" y="12.5" width="7.5" height="7.5" rx="1"/><rect x="13" y="12.5" width="7.5" height="7.5" rx="1"/><rect x="8.2" y="4" width="7.5" height="7.5" rx="1"/>',
    "chat": '<path d="M4 5.5h16v10H10l-4.5 3.5v-3.5H4z"/><path d="M8.5 10.5h7"/>',
    "chatheart": '<path d="M4 5.5h16v10H10l-4.5 3.5v-3.5H4z"/><path d="M12 13.2s-2.8-1.6-2.8-3.5a1.5 1.5 0 0 1 2.8-.8 1.5 1.5 0 0 1 2.8.8c0 1.9-2.8 3.5-2.8 3.5z"/>',
    "coins": '<ellipse cx="12" cy="6.5" rx="6.5" ry="2.5"/><path d="M5.5 6.5v3.5c0 1.4 2.9 2.5 6.5 2.5s6.5-1.1 6.5-2.5V6.5"/><path d="M5.5 10v3.5c0 1.4 2.9 2.5 6.5 2.5s6.5-1.1 6.5-2.5V10"/><path d="M5.5 13.5V17c0 1.4 2.9 2.5 6.5 2.5s6.5-1.1 6.5-2.5v-3.5"/>',
    "dua": '<path d="M11 20c-3 0-6-2-7-5l-1.5-5.5a1.2 1.2 0 0 1 2.3-.6L6 12"/><path d="M6 12V6.5a1.2 1.2 0 0 1 2.4 0v5.5c0 2 1 3.5 2.6 4.5"/><path d="M13 20c3 0 6-2 7-5l1.5-5.5a1.2 1.2 0 0 0-2.3-.6L18 12"/><path d="M18 12V6.5a1.2 1.2 0 0 0-2.4 0v5.5c0 2-1 3.5-2.6 4.5"/>',
    "bulb": '<path d="M9 17h6M10 20.5h4"/><path d="M12 3.5a5.5 5.5 0 0 0-3.2 10c.7.5 1.2 1.3 1.2 2.2V17h4v-1.3c0-.9.5-1.7 1.2-2.2A5.5 5.5 0 0 0 12 3.5z"/>',
    "ball": '<circle cx="12" cy="12" r="8.5"/><path d="M3.8 9.5c3 1.5 6 4.5 7 11M20.2 9.5c-3 1.5-6 4.5-7 11M7 4.8c2.5 2 7.5 2 10 0"/>',
    "hourglass": '<path d="M7 3.5h10M7 20.5h10"/><path d="M8 3.5c0 4 4 5.5 4 8.5s-4 4.5-4 8.5M16 3.5c0 4-4 5.5-4 8.5s4 4.5 4 8.5"/>',
}


def icon(name, x, y, size, stroke=INK, sw=1.6, fill="none"):
    s = size / 24
    return (f'<g transform="translate({f(x)} {f(y)}) scale({f(s)})" fill="{fill}" stroke="{stroke}" '
            f'stroke-width="{f(sw/s if False else sw)}" stroke-linecap="round" stroke-linejoin="round">{ICONS[name]}</g>')


def icon_svg(name, stroke=INK, sw=1.7, fill="none", size="100%"):
    return (f'<svg viewBox="0 0 24 24" width="{size}" height="{size}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}" '
            f'stroke-linecap="round" stroke-linejoin="round" xmlns="http://www.w3.org/2000/svg">{ICONS[name]}</svg>')
