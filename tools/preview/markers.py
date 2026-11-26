# Shape markers for the View Type preview harness.
# The raster check (preview = block) cannot see a wrong view branch inside DrawByType, because the preview and the
# block both come from it. These markers look only at the block that is built and test that it is the view the
# dialog label names. Round 3 (supervisor round-2 finding 2): every marker needs a POSITIVE feature of its own view
# (sizes + what must be there + what must not), so it fails on the drawing of any other view and on an empty
# drawing; harness.py checks exactly that for every case (marker cross-check).
# Features were read from the drawings (scratchpad pv_fingerprint.py, 2026-11-14), e.g. bolt Front = no circle,
# height = across corners e, width = k + L; pipe section = two concentric circles and nothing else.
# Each marker returns (name, ok, detail). Size tolerance 0.05 mm.
import math
import minilisp as M

TOL = 0.05


def outline(ents): return [e for e in ents if e.get(62) not in (1, 8)]       # no centre lines, no hatch


def size(ents):
    b = M.bbox(outline(ents))
    return (0.0, 0.0) if not b else (b[2] - b[0], b[3] - b[1])


def of(ents, typ, col=None):
    return [e for e in outline(ents) if e.get(0) == typ and (col is None or (e.get(62) or 7) == col)]


def circles(ents): return of(ents, 'CIRCLE')


def near(a, b, tol=TOL): return a is not None and b is not None and abs(a - b) <= tol


def radii(ents): return sorted({round(e[40], 4) for e in circles(ents)})


def has_r(ents, r, typ='CIRCLE'): return any(near(e[40], r) for e in of(ents, typ))


def bulged(ents): return [e for e in outline(ents) if e.get(0) == 'LWPOLYLINE' and any(e.get('bulges', []))]


def lines(ents, col): return of(ents, 'LINE', col)


def hidden(ents): return [e for e in ents if e.get(0) == 'LINE' and e.get(62) == 2]


def mk(name, ok, detail): return (name, bool(ok), detail)


def wh(ents, w, h): ww, hh = size(ents); return near(ww, w) and near(hh, h)


def sizes(ents): ww, hh = size(ents); return f'{ww:.2f} x {hh:.2f}'


def section_only(ents, od, t):
    """a pipe cross-section : exactly two concentric circles OD/2 and OD/2 - t, nothing else drawn"""
    cs = circles(ents); others = [e for e in outline(ents) if e.get(0) != 'CIRCLE']
    ok = (len(cs) == 2 and not others and near(cs[0][10][0], cs[1][10][0]) and near(cs[0][10][1], cs[1][10][1])
          and sorted(round(e[40], 3) for e in cs) == sorted([round(od / 2 - t, 3), round(od / 2, 3)]))
    return ok, f'circles {radii(ents)}, other outline entities {len(others)}'


# ------------------------------------------------------------------ SPBolt (stype vt dims L full)
def bolt(stype, vt, dims, L, full, ents):
    curved = circles(ents) or of(ents, 'ARC')
    if stype in ('HB', 'HN'):
        s, k = dims[2], dims[3]; e = s * 2 / math.sqrt(3)
        w = k + (L or 0) if stype == 'HB' else k        # HN : dims[3] = nut height m
        if vt == 'F': return [mk('front: no circle, height = across corners e, width = ' + ('k + L' if stype == 'HB' else 'm'),
                                 not curved and wh(ents, w, e), f'{sizes(ents)}, want {w:.2f} x {e:.2f}, curves {len(curved)}')]
        if vt == 'S2': return [mk('side: no circle, height = across flats s, width = ' + ('k + L' if stype == 'HB' else 'm'),
                                  not curved and wh(ents, w, s), f'{sizes(ents)}, want {w:.2f} x {s:.2f}, curves {len(curved)}')]
        thread = (not of(ents, 'ARC', 3)) if stype == 'HB' else bool(of(ents, 'ARC', 3))
        return [mk('top: circle inside the hexagon, height e, width s' + (' + 3/4 thread arc' if stype == 'HN' else ''),
                   bool(circles(ents)) and thread and wh(ents, s, e), f'{sizes(ents)}, want {s:.2f} x {e:.2f}, circles {len(circles(ents))}')]
    if stype == 'WB':
        dk, k = dims[2], dims[3]
        if vt == 'F': return [mk('front: no circle, height = head dia dk, width = k + L', not curved and wh(ents, k + (L or 0), dk),
                                 f'{sizes(ents)}, want {k + (L or 0):.2f} x {dk:.2f}')]
        return [mk('top: round head circle dk/2', has_r(ents, dk / 2) and wh(ents, dk, dk), f'radii {radii(ents)}, {sizes(ents)}')]
    din, dout, tk = dims[0], dims[1], dims[2]
    if vt == 'F': return [mk('front: edge view, no curve, OD high x thickness wide', not curved and wh(ents, tk, dout), f'{sizes(ents)}, want {tk} x {dout}')]
    if stype == 'FW': return [mk('top: washer face, circles OD/2 and ID/2', has_r(ents, dout / 2) and has_r(ents, din / 2), f'radii {radii(ents)}')]
    return [mk('top: split ring, arcs OD/2 and ID/2 (no full circle)', has_r(ents, dout / 2, 'ARC') and has_r(ents, din / 2, 'ARC') and not circles(ents),
               f'arcs {sorted(round(e[40], 3) for e in of(ents, "ARC"))}, circles {len(circles(ents))}')]


# ------------------------------------------------------------------ SPPipe (ptype vt dims L)
def pipe(ptype, vt, dims, L, ents):
    od, t = dims[0], dims[1]
    if ptype in ('P', 'SL'):
        if vt == 'S2':
            ok, d = section_only(ents, od, t); return [mk('section: two concentric circles only', ok, d)]
        return [mk('side band: no circle, length L x OD', not circles(ents) and wh(ents, L, od), f'{sizes(ents)}, L {L} OD {od}')]
    if ptype in ('RED', 'ERED'):
        if vt == 'F':
            ok, d = section_only(ents, od, t); return [mk('front: large end, two concentric circles OD1 only', ok, d)]
        if vt == 'T2':
            ok, d = section_only(ents, dims[2], dims[3]); return [mk('section: small end, two concentric circles OD2 only', ok, d)]
        return [mk('side: taper, no circle, length H x OD1', not circles(ents) and wh(ents, dims[4], od), f'{sizes(ents)}, H {dims[4]} OD1 {od}')]
    if vt == 'T2':
        ok, d = section_only(ents, od, t); return [mk('section: two concentric circles only', ok, d)]
    if ptype == 'CAP':
        if vt == 'F':
            ok, d = section_only(ents, od, t); return [mk('front: open end, two concentric circles only', ok, d)]
        return [mk('side: dome (ellipse), no circle, length E x OD', bool(of(ents, 'ELLIPSE')) and not circles(ents) and wh(ents, dims[2], od),
                   f'{sizes(ents)}, E {dims[2]} OD {od}, ellipses {len(of(ents, "ELLIPSE"))}')]
    legs = len(lines(ents, 7))
    if vt == 'S2':
        if ptype in ('TE', 'RT'):
            C = dims[2]; up = C if ptype == 'TE' else dims[4]
            return [mk('side: run + branch outline, no circle, no bend, 2C x (branch + OD/2)', not circles(ents) and not bulged(ents) and wh(ents, 2 * C, up + od / 2),
                       f'{sizes(ents)}, want {2 * C:.2f} x {up + od / 2:.2f}')]
        return [mk('side: bend (bulged outline), no circle, no ellipse', bool(bulged(ents)) and not circles(ents) and not of(ents, 'ELLIPSE'),
                   f'bulged {len(bulged(ents))}, circles {len(circles(ents))}, ellipses {len(of(ents, "ELLIPSE"))}')]
    # Front
    if ptype.startswith('EL45'):
        return [mk('front: opening seen as an ellipse + straight legs, no circle', bool(of(ents, 'ELLIPSE')) and legs >= 2 and not circles(ents),
                   f'ellipses {len(of(ents, "ELLIPSE"))}, legs {legs}, circles {len(circles(ents))}')]
    if ptype.startswith('EL180'):
        centres = {(round(e[10][0], 3), round(e[10][1], 3)) for e in circles(ents) if near(e[40], od / 2)}
        return [mk('front: two openings (OD circles at two centres) + legs', len(centres) >= 2 and legs >= 1, f'opening centres {len(centres)}, legs {legs}')]
    if ptype in ('TE', 'RT'):
        ob = od if ptype == 'TE' else dims[3]
        return [mk('front: one branch opening circle + run pipe lines, 2C x OD', len(circles(ents)) == 1 and has_r(ents, ob / 2) and legs >= 2 and wh(ents, 2 * dims[2], od),
                   f'circles {radii(ents)}, legs {legs}, {sizes(ents)}')]
    return [mk('front: one opening circle OD/2 + straight legs', len(circles(ents)) == 1 and has_r(ents, od / 2) and legs >= 2, f'circles {radii(ents)}, legs {legs}')]


# ------------------------------------------------------------------ SPProfile (stype vt dims L)
def profile(stype, vt, dims, L, ents):
    sec_h, sec_w = dims[0], dims[1]
    white, yellow = len(lines(ents, 7)), len(hidden(ents))
    if vt == 'S2':
        return [mk('section: closed outline only (no edge or hidden lines), width B x height H', not lines(ents, 7) and not yellow and wh(ents, sec_w, sec_h),
                   f'{sizes(ents)}, want {sec_w} x {sec_h}, lines {white}/{yellow}')]
    want_h = sec_h if vt == 'F' else sec_w
    if stype in ('HB', 'IB', 'CH'):
        # elevation : flange faces seen as white lines, web hidden; plan : web seen as hidden (yellow) lines only
        feat = (white >= 2 and not yellow) if vt == 'F' else (yellow > 0 and not white)
        what = 'flange lines white, no hidden' if vt == 'F' else 'web as hidden lines, no white lines'
    elif stype == 'SQ':
        feat, what = white >= 2 and yellow > 0, 'wall lines white + inner hidden'
    else:
        # angle (A B t) : front sees the horizontal leg as a white line t above the bottom edge, the plan sees the
        # vertical leg as a white line t below the top edge (mirror images, so the position tells them apart)
        b = M.bbox(outline(ents)); t = dims[2]
        ys = [e[10][1] for e in lines(ents, 7) if near(e[10][1], e[11][1])]
        at = None if not b else (b[1] + t) if vt == 'F' else (b[3] - t)
        feat = at is not None and any(near(y, at) for y in ys)
        what = 'leg line white, t above the bottom' if vt == 'F' else 'leg line white, t below the top'
    return [mk(('front: elevation, ' if vt == 'F' else 'top: plan, ') + f'length L x {"H" if vt == "F" else "B"}, {what}',
               wh(ents, L, want_h) and feat, f'{sizes(ents)}, want {L} x {want_h}, white {white} hidden {yellow}')]


# ------------------------------------------------------------------ SPTap (vt dims L blind engage chamf hatch)
def tap(vt, dims, ents):
    if vt == 'T2':
        return [mk('top: drill circle Ddr/2 + 3/4 thread arc', has_r(ents, dims[2] / 2) and bool(of(ents, 'ARC', 3)), f'radii {radii(ents)}, thread arcs {len(of(ents, "ARC", 3))}')]
    return [mk('section: axial lines, no circle or arc, height = thread dia', not circles(ents) and not of(ents, 'ARC') and len(lines(ents, 7)) >= 3 and near(size(ents)[1], dims[0]),
               f'{sizes(ents)}, D {dims[0]}, lines {len(lines(ents, 7))}')]


# ------------------------------------------------------------------ SPGear / SPSprocket (vt dims)
def wheel(vt, face, ents, allents):
    cs = [e for e in allents if e.get(0) == 'CIRCLE']
    if vt == 'F':
        centre = {(round(e[10][0], 3), round(e[10][1], 3)) for e in cs}
        return [mk('front: concentric circles incl. the pitch circle (centre line colour)', len(cs) >= 3 and len(centre) == 1 and any(e.get(62) == 1 for e in cs),
                   f'circles {len(cs)}, centres {len(centre)}')]
    return [mk('side: face width band (outline), no circle', not cs and bool(of(allents, 'LWPOLYLINE')) and near(size(allents)[0], face),
               f'{sizes(allents)}, face {face}, circles {len(cs)}')]


# ------------------------------------------------------------------ SPBearing (kind vt dims)
def bearing(kind, vt, dims, ents, allents):
    if kind == 'BALL':
        if vt == 'F':
            pitch = any(e.get(0) == 'CIRCLE' and e.get(62) == 1 for e in allents)
            return [mk('front: circles D/2 and d/2 + pitch circle', has_r(ents, dims[1] / 2) and has_r(ents, dims[0] / 2) and pitch, f'radii {radii(ents)}')]
        return [mk('section: symbol, no circle, width B x height D', not circles(ents) and wh(ents, dims[2], dims[1]), f'{sizes(ents)}, want {dims[2]} x {dims[1]}')]
    if kind == 'UCP':
        # sizes as lower bounds: with typed (custom) dimensions the module's housing arc (max(H2-H, 0.55 insert))
        # and slots (N1 = 1.4 N around J = 0.75 L) can reach past the nominal H2 / L (supervisor round 3, info 6);
        # the features (bore circle, arcs) still tell the three views apart
        L, A, H2 = dims[1], dims[2], dims[8]
        ww, hh = size(ents)
        if vt == 'F': return [mk('front: bore circle + housing arc, at least L x H2', has_r(ents, dims[0] / 2) and bool(of(ents, 'ARC')) and ww >= L - TOL and hh >= H2 - TOL,
                                 f'{sizes(ents)}, want >= {L} x {H2}')]
        if vt == 'S2': return [mk('side: no circle or arc, A wide, at least H2 high', not circles(ents) and not of(ents, 'ARC') and near(ww, A) and hh >= H2 - TOL,
                                  f'{sizes(ents)}, want {A} x >= {H2}')]
        return [mk('top: slot ends (arcs), no circle, at least L long, A wide', bool(of(ents, 'ARC')) and not circles(ents) and ww >= L - TOL and near(hh, A),
                   f'{sizes(ents)}, want >= {L} x {A}')]
    if kind == 'UCF':
        L, N, depth = dims[1], dims[6], max(dims[2], dims[7])
        lat_h = L
    else:   # UCFL (bore H L A J A1 A2 N A6 B S)
        L, N, depth = dims[2], dims[7], max(dims[3], dims[8])
        lat_h = dims[1]
    if vt == 'F':
        holes = [e for e in circles(ents) if near(e[40], N / 2) and not (near(e[10][0], 0) and near(e[10][1], 0))]
        return [mk('front: bolt hole circles N/2 off centre, flange L x ' + ('L' if kind == 'UCF' else 'H'),
                   len(holes) >= 2 and wh(ents, L, lat_h), f'holes {len(holes)}, {sizes(ents)}, want {L} x {lat_h}')]
    if vt == 'S2': return [mk('side: profile, no circle, depth x ' + ('L' if kind == 'UCF' else 'H'), not circles(ents) and wh(ents, depth, lat_h),
                              f'{sizes(ents)}, want {depth} x {lat_h}')]
    return [mk('top: profile turned, no circle, L x depth', not circles(ents) and wh(ents, L, depth), f'{sizes(ents)}, want {L} x {depth}')]


# ------------------------------------------------------------------ SPChain (vt dims L)
def chain(vt, dims, L, ents, allents):
    dr, h, pinlen = dims[1], dims[3], dims[6]
    tall = max(h, dr)            # a typed chain can have rollers bigger than the plates (supervisor round 3, info 6)
    rollers = [e for e in circles(ents) if near(e[40], dr / 2)]
    hatch = [e for e in allents if e.get(62) == 8]
    if vt == 'T2':
        return [mk('side: roller circles, no hatch, height max(plate h, roller)', len(rollers) >= 1 and not hatch and near(size(ents)[1], tall),
                   f'{len(rollers)} rollers r {dr / 2}, hatch {len(hatch)}, {sizes(ents)}')]
    return [mk('section: hatched, no roller circle, pin length x max(plate h, roller)', bool(hatch) and not rollers and wh(ents, pinlen, tall),
               f'hatch {len(hatch)}, rollers {len(rollers)}, {sizes(ents)}, want {pinlen} x {tall}')]


def check(module, args, ents):
    a = list(args)
    if module == 'SPBolt': return bolt(a[0], a[1], a[2], a[3], a[4], ents)
    if module == 'SPPipe': return pipe(a[0], a[1], a[2], a[3], ents)
    if module == 'SPProfile': return profile(a[0], a[1], a[2], a[3], ents)
    if module == 'SPTap': return tap(a[0], a[1], ents)
    if module == 'SPGear': return wheel(a[0], a[1][2], outline(ents), ents)
    if module == 'SPSprocket': return wheel(a[0], a[1][3], outline(ents), ents)
    if module == 'SPBearing': return bearing(a[0], a[1], a[2], outline(ents), ents)
    if module == 'SPChain': return chain(a[0], a[1], a[2], outline(ents), ents)
    return []
