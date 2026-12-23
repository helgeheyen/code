#!/usr/bin/env python3
"""Erzeugt Laser-Vorlagen (SVG + DXF) fuer Esenser Weihnachtsanhaenger. Einheit: mm.

pip install shapely ezdxf matplotlib
"""
import math
from pathlib import Path

import ezdxf
from matplotlib.font_manager import FontProperties
from matplotlib.textpath import TextPath
from shapely import affinity as A
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import unary_union as U

OUT = Path(__file__).parent
R, RI, GY = 45, 41, -17      # Aussenradius, Innenradius, Bodenhoehe
MIN_WEB = 1.0                # duennster erlaubter Steg
FONT = FontProperties(family=["Carlito", "DejaVu Sans"], weight="bold")


def line(*pts, w=1.4):
    return LineString(pts).buffer(w / 2, cap_style="flat", join_style="mitre")


def ell(x, y, a, b, rot=0):
    return A.rotate(A.scale(Point(x, y).buffer(1, 32), a, b), rot, origin=(x, y))


def arch(x, y, w, h):
    """Rundbogenfenster, unten mittig bei (x, y)."""
    return U([box(x - w / 2, y, x + w / 2, y + h - w / 2), Point(x, y + h - w / 2).buffer(w / 2, 16)])


def star(x, y, r):
    p = [(x + (r if i % 2 == 0 else r * .45) * math.sin(i * math.pi / 5),
          y + (r if i % 2 == 0 else r * .45) * math.cos(i * math.pi / 5)) for i in range(10)]
    return Polygon(p)


def hang(x, y, r):
    """Stern, der an einem Steg vom Rahmen haengt."""
    return U([star(x, y, r), line((x, y), (x, math.sqrt((RI + 1) ** 2 - x * x)), w=1.2)])


def text(s, y, size):
    polys = [Polygon(p) for p in TextPath((0, 0), s, size=size, prop=FONT).to_polygons() if len(p) > 3]
    g = Polygon()
    for p in sorted(polys, key=lambda p: -p.area):
        g = g.symmetric_difference(p.buffer(0))
    x0, _, x1, _ = g.bounds
    return A.translate(g, -(x0 + x1) / 2, y)


def frame():
    disc = Point(0, 0).buffer(R, 128)
    ring = disc.difference(Point(0, 0).buffer(RI, 128))
    ground = disc.intersection(box(-R, -R, R, GY))
    return U([ring, ground, box(-6, R - 2, 6, R + 2.5), Point(0, R + 5).buffer(5, 32)])


# Jedes Motiv liefert: Silhouette, Ausschnitte, Gravurlinien
def kirche():
    tx = -12
    s = [box(tx - 7, GY, tx + 7, 13), box(tx - 8, 12, tx + 8, 13.6),
         Polygon([(tx - 7.5, 13.5), (tx + 7.5, 13.5), (tx + 4.2, 19), (tx, 36), (tx - 4.2, 19)]),
         line((tx, 34), (tx, 40), w=1.4), line((tx - 2, 37), (tx + 2, 37), w=1.4),
         box(tx + 6, GY, 14, -4),
         box(tx + 6, -4.2, 19, 6),
         Polygon([(11, GY), (25, GY), (25, -3), (18, 8), (11, -3)]),   # Querschiff
         box(24, GY, 30, -7), Polygon([(24, -7.2), (31, -7.2), (25, -1), (24, -1)]),   # Apsis
         hang(12, 24, 4.5), hang(24, 19, 3.5)]
    c = [arch(tx - 2.6, 3, 2.6, 7), arch(tx + 2.6, 3, 2.6, 7), arch(tx, GY + 2, 4, 7.5),
         Point(tx, -3).buffer(2, 32), arch(-2, -14, 2.6, 8), arch(2.7, -14, 2.6, 8), arch(7.4, -14, 2.6, 8),
         arch(15.6, -14, 2.8, 9), arch(20.4, -14, 2.8, 9), Point(18, 0).buffer(1.6, 24), arch(27.5, -14, 2.2, 5)]
    e = [[(tx - 7, 1), (tx + 7, 1)], [(tx - 7, -7), (tx + 7, -7)], [(tx - 4.2, 19), (tx + 4.2, 19)],
         [(tx - 1.6, 19), (tx, 35)], [(tx + 1.6, 19), (tx, 35)], [(-5, -4), (11, -4)],
         [(11, GY), (11, -3), (18, 8), (25, -3), (25, GY)]]
    return s, c, e


def muehle():
    hx, hy, L = 0, 18, 19
    body = U([Polygon([(-11, GY), (11, GY), (9.6, -3), (-9.6, -3)]),
              Polygon([(-8.6, -3), (8.6, -3), (5.6, 15), (-5.6, 15)]),
              U([ell(0, 15, 6.6, 7.5)]).intersection(box(-9, 14.5, 9, 30))])
    s = [body, box(-15, -4, 15, -2.4), box(-15, .6, 15, 1.8)]
    s += [box(x - .6, -3, x + .6, 1.5) for x in (-14.4, -11.5, 11.5, 14.4)]
    s += [line((-14, -3.5), (-9.5, -9), w=1.4), line((14, -3.5), (9.5, -9), w=1.4)]
    c, e = [arch(0, GY + 1.5, 4.4, 8), arch(-6.3, -13, 2.4, 5), arch(6.3, -13, 2.4, 5), arch(0, 4, 2.8, 5)], []
    for k in range(4):
        rot = lambda g: A.rotate(g, 45 + 90 * k, origin=(hx, hy))
        s += [rot(box(hx, hy - .8, hx + L, hy + .8)), rot(box(hx + 5, hy - .8, hx + L, hy + 4.6))]
        for i in range(4):
            x = hx + 6.1 + i * 3.25
            w = rot(box(x, hy + .8, x + 2.1, hy + 3.4))
            if w.distance(body) > MIN_WEB and w.distance(box(-15, .6, 15, 1.8)) > MIN_WEB:
                c.append(w)
            else:
                e.append(list(w.exterior.coords))
    s += [Point(hx, hy).buffer(2, 24), hang(-25, 18, 3.8), hang(25, 18, 3.8)]
    e += [list(Point(hx, hy).buffer(1.1, 16).exterior.coords), [(-9.6, -4), (9.6, -4)], [(-5.6, 15), (5.6, 15)]]
    return s, c, e


def baer():
    wall = [box(-17, GY, 17, -6)] + [box(x, -7, x + 5.2, -2) for x in (-17, -7.4, 2.2, 11.8)]
    wall += [Polygon([(x, GY), (x + 3.4, GY), (x + 3.4, -8.5), (x + 1.7, -5.5), (x, -8.5)]) for x in (-32.6, -29.5, -26.4, -23.3, -20.2)]
    b = U([ell(1, 9, 8, 11.5, 6), ell(-1.5, 23, 6.3, 5.8), ell(-7, 21.6, 4.2, 2.7, 8),
           ell(-1.2, 28.6, 2.1, 2.2), ell(3.2, 27, 2.1, 2.2),
           ell(-3, -.5, 3.6, 6), ell(5.5, -.5, 4.2, 6), ell(-5.2, -4.6, 4.2, 1.8), ell(4, -4.6, 5, 1.8),
           ell(9.2, 1.5, 1.8, 1.6),
           LineString([(-2, 15), (-9, 11), (-13, 14)]).buffer(2.3),
           LineString([(4, 16), (11, 21), (12, 27)]).buffer(2.4)])
    b = b.buffer(1.2).buffer(-2.2).buffer(1)          # weiche Uebergaenge
    s = wall + [b, A.rotate(box(7.4, 27.6, 17, 32.4), 12),   # Backstein
                hang(-22, 23, 3.8), hang(25, 16, 3.5)]
    c = [arch(-9.8, GY + 2, 2.4, 6), arch(0, GY + 2, 4.4, 7.5), arch(9.8, GY + 2, 2.4, 6), Point(-4.4, 24.2).buffer(.75, 16)]
    e = [[(-10.6, 20.4), (-7.5, 19.9), (-5.2, 20.6)], list(ell(-10.3, 22.7, .9, .7).exterior.coords),
         [(-2, 12.6), (-8.6, 8.9)], [(5.4, 13.8), (10.6, 18)], [(1.4, -4), (1.2, 2.5)],
         [(-17, -7), (17, -7)],
         [(-7, 18.4), (-2, 16.6), (5.5, 18)], [(-6, 16.6), (-2, 14.9), (6, 16.2)]]   # Halsband
    e += [[(x, GY), (x, -8.5)] for x in (-29.35, -26.25, -23.15, -20.05)]
    e += [[(x, 7 + d), (x + .9, 5 + d)] for x, d in ((-2, 0), (1, 2), (4, 0), (-.5, -3), (2.8, -3), (5.2, 4))]
    return s, c, e


def rathaus():
    s = [box(-26, GY, 26, 2), box(-27.5, 1, 27.5, 2.8), Polygon([(-27, 2.5), (27, 2.5), (17, 17), (-17, 17)]),
         box(-13, 16, -9, 22), box(9, 16, 13, 22), box(-13.7, 21, -8.3, 22.4), box(8.3, 21, 13.7, 22.4),
         hang(0, 29, 5), hang(-21, 27, 3.3), hang(21, 27, 3.3)]
    xs = (-21.5, -14.5, -7.5, 7.5, 14.5, 21.5)
    c = [box(x - 1.6, y, x + 1.6, y + 5) for x in xs for y in (-13.5, -5)]
    c += [arch(0, GY + 1.2, 4.6, 8.2), box(-1.6, -5, 1.6, 0)]
    c += [arch(x, 6.5, 2.4, 3.6) for x in (-10, 0, 10)]
    e = [[(-26, -7.2), (-4, -7.2)], [(4, -7.2), (26, -7.2)], [(-26, 1), (26, 1)],
         [(-4, GY), (-4, 1)], [(4, GY), (4, 1)]]
    e += [[(a, y), (b, y)] for a, b in ((-26, -23.9), (23.9, 26)) for y in (-15, -13, -11, -9, -5, -3, -1)]
    e += [[(x - 2.2, 5.2), (x - 2.2, 10.4), (x, 12), (x + 2.2, 10.4), (x + 2.2, 5.2)] for x in (-10, 0, 10)]
    return s, c, e


MOTIVE = [("st-magnus-kirche", "St.-Magnus-Kirche", kirche), ("peldemuehle", "Peldemühle", muehle),
          ("esenser-baer", "Bärenstadt", baer), ("rathaus", "Rathaus", rathaus)]


def build(title, fn):
    s, c, e = fn()
    part = U([frame()] + s).difference(U(c + [Point(0, R + 5).buffer(2, 32)]))
    # Splitterluecken unter 0,4 mm schliessen, damit nichts verkohlt
    part = Polygon(part.exterior, [h for h in part.interiors if Polygon(h).area > .8]) if part.geom_type == "Polygon" else part
    assert part.geom_type == "Polygon" and part.is_valid, f"{title}: nicht aus einem Stueck"
    core = part.buffer(-MIN_WEB / 2 + .02)
    assert core.geom_type == "Polygon", f"{title}: Steg duenner als {MIN_WEB} mm"
    lines = []
    for l in e:                                       # Gravur nur auf dem Material
        g = LineString(l).intersection(part.buffer(-.3))
        lines += [x for x in getattr(g, "geoms", [g]) if x.geom_type == "LineString" and x.length > .3]
    txt = U([text(title, -25.5, 6.5), text("ESENS", -37, 10)])
    assert part.buffer(-1).contains(txt), f"{title}: Text ragt ueber den Rand"
    return part.simplify(.01), lines, txt


def rings(g):
    for p in getattr(g, "geoms", [g]):
        yield p.exterior.coords
        for h in p.interiors:
            yield h.coords


def d(rs, close=True):
    return " ".join("M" + "L".join(f"{x:.3f},{-y:.3f}" for x, y in (list(r)[:-1] if close else r)) + ("Z" if close else "") for r in rs)


def group(p, l, t, name):
    # Reihenfolge = Arbeitsreihenfolge: gravieren, Innenkonturen, Aussenkontur
    return f'''<g id="{name}">
<path class="gravur-flaeche" d="{d(rings(t))}" fill="#000000" fill-rule="evenodd" stroke="none"/>
<path class="gravur-linie" d="{d([x.coords for x in l], False)}" fill="none" stroke="#0000ff" stroke-width="0.1"/>
<path class="schnitt-innen" d="{d([h.coords for h in p.interiors])}" fill="none" stroke="#ff0000" stroke-width="0.1"/>
<path class="schnitt-aussen" d="{d([p.exterior.coords])}" fill="none" stroke="#ff0000" stroke-width="0.1"/>
</g>'''


def write(name, items, bounds):
    x0, y0, x1, y1 = bounds
    w, h = x1 - x0, y1 - y0
    body = "\n".join(group(*i) for i in items)
    (OUT / f"{name}.svg").write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w:g}mm" height="{h:g}mm" viewBox="{x0:g} {-y1:g} {w:g} {h:g}">\n{body}\n</svg>\n')
    doc = ezdxf.new("R2010")
    doc.units = ezdxf.units.MM
    for n, col in (("GRAVUR_FLAECHE", 7), ("GRAVUR_LINIE", 5), ("SCHNITT_INNEN", 1), ("SCHNITT_AUSSEN", 1)):
        doc.layers.add(n, color=col)
    m = doc.modelspace()
    for p, l, t, _ in items:
        for r in rings(t):
            m.add_lwpolyline(list(r)[:-1], close=True, dxfattribs={"layer": "GRAVUR_FLAECHE"})
        for x in l:
            m.add_lwpolyline(list(x.coords), dxfattribs={"layer": "GRAVUR_LINIE"})
        for r in p.interiors:
            m.add_lwpolyline(list(r.coords)[:-1], close=True, dxfattribs={"layer": "SCHNITT_INNEN"})
        m.add_lwpolyline(list(p.exterior.coords)[:-1], close=True, dxfattribs={"layer": "SCHNITT_AUSSEN"})
    doc.saveas(OUT / f"{name}.dxf")


def main():
    sheet, wood = [], []
    for i, (name, title, fn) in enumerate(MOTIVE):
        p, l, t = build(title, fn)
        write(name, [(p, l, t, name)], (-47, -47, 47, 57))
        dx, dy = 48 + 94 * (i % 2), 48 + 104 * (1 - i // 2)
        mv = lambda g: A.translate(g, dx, dy)
        sheet.append((mv(p), [mv(x) for x in l], mv(t), name))
        print(f"{name}: {p.bounds[2]-p.bounds[0]:.0f} x {p.bounds[3]-p.bounds[1]:.0f} mm, {len(p.interiors)} Ausschnitte")
        q = sheet[-1]
        wood.append(f'<path d="{d(rings(q[0]))}" fill="#dcb27c" fill-rule="evenodd" stroke="#6b4320" stroke-width=".35"/>'
                    f'<path d="{d([x.coords for x in q[1]], False)}" fill="none" stroke="#5a3515" stroke-width=".35"/>'
                    f'<path d="{d(rings(q[2]))}" fill="#5a3515" fill-rule="evenodd"/>')
    write("alle-anhaenger", sheet, (0, 0, 190, 210))
    (OUT / "vorschau.svg").write_text('<svg xmlns="http://www.w3.org/2000/svg" width="950" height="1050" viewBox="0 -210 190 210">'
                                      '<rect y="-210" width="190" height="210" fill="#f7f5f0"/>' + "".join(wood) + "</svg>\n")


if __name__ == "__main__":
    main()
