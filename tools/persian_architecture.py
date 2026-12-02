"""Low-draw-call stonework and geometric tile inlays for Saina's cutaway estate."""
import math


def interior(kit, color, wall, hero=False, left_height=2.4):
    # Coordinates are on the two inward-facing cutaway walls. Detail is batched
    # into the existing masonry, tile, wood and glass material surfaces.
    P = kit.prim
    stone = color(wall)
    cream = color("plaster")
    blue = (.035, .24, .47)
    turquoise = (.045, .54, .54)
    gold = (.90, .56, .15)
    zinc = (.18, .25, .30)
    wood = color("wood_dark")

    def face(side, u, y, depth):
        return (u, y, depth) if side == 0 else (depth, y, -u)

    def poly(side, mat, pts, tint, depth):
        p = P(mat, mat)
        n = (0, 0, 1) if side == 0 else (1, 0, 0)
        verts = [p.vertex(face(side, x, y, depth), n, tint) for x, y in pts]
        for i in range(1, len(verts) - 1):
            (ax, ay), (bx, by), (cx, cy) = pts[0], pts[i], pts[i+1]
            if (bx-ax)*(cy-ay) - (by-ay)*(cx-ax) > 0:
                p.tri(verts[0], verts[i], verts[i+1])
            else:
                p.tri(verts[0], verts[i+1], verts[i])

    def block(side, u, y, w, h, depth, thickness, mat, tint):
        size = (w, h, thickness) if side == 0 else (thickness, h, w)
        P(mat, mat).box(face(side, u, y, depth), size, tint)

    def diamond(u, y, r):
        return [(u-r, y), (u, y-r), (u+r, y), (u, y+r)]

    for side in (0, 1):
        if hero:
            # Two separate stone piers and an open pointed iwan through the rear
            # wall. The side façade has no opening, so rooms retain silhouettes.
            if side == 0:
                for u in (-1.25, 1.25):
                    block(side, u, 1.2, 1.5, 2.4, -1.91, .18, wall, stone)
                block(side, 0, 2.23, 1.0, .34, -1.91, .18, wall, stone)
                a = [(.50,1.44),(.41,1.64),(.25,1.81),(0,2.06)]
                for s in (-1,1):
                    for (x0,y0),(x1,y1) in zip(a,a[1:]):
                        pts = [(s*x0,y0),(s*x1,y1),(s*x1,2.061),(s*x0,2.061)]
                        if s == -1: pts.reverse()
                        poly(side, wall, pts, stone, -1.818)
            else:
                block(side, 0, 1.2, 4.0, 2.4, -1.91, .18, wall, stone)
        for y,h,tint in ((.14,.20,blue),(.27,.045,gold),(2.05,.12,blue),(2.19,.055,cream),(2.29,.13,stone)):
            if side == 1 and y + h/2 > left_height:
                continue
            # Do not draw the lower trim over the walk-through opening.
            spans = ((-1.25,1.5),(1.25,1.5)) if hero and side==0 and y<1 else ((0,4),)
            for u,w in spans:
                block(side, u, y, w, h, -1.792, .07 if y>2.19 else .028, "tile_cream", tint)
        for k in range(24):
            u = -1.90 + k*.16
            for y,r in ((.14,.064),(2.05,.052)):
                if side == 1 and y + r > left_height:
                    continue
                if hero and side==0 and y<1 and abs(u)<.55: continue
                poly(side, "tile_cream", diamond(u,y,r), gold if k%2==0 else turquoise, -1.771)

        if not hero:
            continue
        # Limestone joints are thin planes rather than an added wall material.
        for row in range(7):
            y = .34 + row*.23
            for k in range(8):
                u = -1.98+k*.5
                if side==0 and abs(u+.25)<.7: continue
                block(side,u+.25,y,.48,.009,-1.816,.004,"plaster",(.57,.37,.23))
                j=u+(.13 if row%2 else .39)
                block(side,j,y+.115,.008,.22,-1.815,.004,"plaster",(.62,.41,.26))
        for u in (-1.72,-.57,.57,1.72):
            for y,w,h,depth in ((.11,.18,.22,-1.73),(1.10,.111,1.78,-1.74),(2.00,.19,.16,-1.72)):
                block(side,u,y,w,h,depth,.12,"plaster",cream)
        centers = (-1.12,1.12)
        for u in centers:
            # Orosi: a wooden lattice over a six-color fan in a pointed arch.
            ring=[(-.46,.35),(.46,.35),(.46,1.26),(.36,1.49),(.20,1.65),(0,1.81),(-.20,1.65),(-.36,1.49),(-.46,1.26)]
            for scale,mat,tint,depth in ((1.13,"plaster",cream,-1.755),(1.03,"wood",wood,-1.739),(.91,"glass",(.65,.78,.72),-1.721)):
                poly(side,mat,[(u+x*scale,1.07+(y-1.07)*scale) for x,y in ring],tint,depth)
            fan=ring[2:]
            colors=[(.84,.22,.09),gold,turquoise,(.19,.40,.75),gold,(.72,.12,.19)]
            for i, ((x,y),(xx,yy)) in enumerate(zip(fan,fan[1:])):
                x,y=.88*x,1.07+.88*(y-1.07)
                xx,yy=.88*xx,1.07+.88*(yy-1.07)
                poly(side,"glass",[(u,1.20),(u+x,y),(u+xx,yy)],colors[i],-1.701)
                poly(side,"wood",[(u-.006,1.20),(u+x-.008,y),(u+x+.008,y),(u+.006,1.20)],wood,-1.697)
            for x in (-.27,0,.27):
                block(side,u+x,.78,.035,.8,-1.688,.027,"wood",wood)
            for y in (.43,.67,.93,1.18):
                block(side,u,y,.83,.032,-1.688,.027,"wood",wood)
            for x in (-.27,0,.27):
                poly(side,"tile_cream",diamond(u+x,.55,.045),zinc,-1.665)
        if side == 1:
            block(side,0,1.18,.76,1.36,-1.78,.05,"tile_cream",blue)
            poly(side,"tile_cream",[(0,1.98),(-.37,1.82),(-.37,1.75),(.37,1.75),(.37,1.82)],blue,-1.75)
            for ix in range(3):
                for iy in range(6):
                    u=(ix-1)*.22
                    y=.67+iy*.20
                    for r,t in ((.098,gold),(.063,turquoise),(.031,cream)):
                        poly(side,"tile_cream",diamond(u,y,r),t,-1.742-r*.05)
            for u in (-1.70, 1.70):
                x,y,z=face(side,u,1.38,-1.62)
                P("glow","glow").box((x,y,z),(.11,.19,.10),color("glow"))
                for yy in (1.25,1.51):
                    P("gold","gold").cylinder((x,yy,z),.086,.044,gold,segments=8)


def floor_inlay(kit, hero=False):
    p = kit.prim("floor_tiles", "floor_tiles")
    colors = ((.035,.22,.43),(.85,.53,.18),(.08,.47,.45),(.91,.74,.52))
    for edge in (-1.0,1.0):
        z = 1.75*edge
        p.plane((0,.011,z),(3.56,.14),colors[0])
        p.plane((z,.011,0),(.14,3.38),colors[0])
        for k in range(20):
            u = -1.62+.17*k
            for x,y in ((u,z),(z,u)):
                r=.054
                p.quad((x-r,.014,y),(x,.014,y+r),(x+r,.014,y),(x,.014,y-r),(0,1,0),colors[1+(k%3)])
    if hero:
        # Walnut and rosewood marquetry. Threshold and medallion remain visible.
        redwood = (.31,.17,.12)
        brass = (.60,.37,.19)
        for col in range(-4, 5):
            for row in range(-4, 5):
                x, z = col*.36, row*.36
                if abs(col) + abs(row) < 3:
                    continue
                for radius, y, tint in ((.119,.008,redwood),(.085,.009,brass),(.054,.010,redwood)):
                    p.quad((x-radius,y,z),(x,y,z+radius),(x+radius,y,z),(x,y,z-radius),(0,1,0),tint)
        for i in range(12):
            a,b,c = [(i+shift)*math.tau/12 for shift in (-.5,0,.5)]
            for layer,tint in enumerate(colors):
                radius=.82-layer*.14
                y=.016+layer*.002
                pt=lambda t,r:(math.cos(t)*r,y,math.sin(t)*r)
                p.quad((0,y,0),pt(c,radius*.68),pt(b,radius),pt(a,radius*.68),(0,1,0),tint)
