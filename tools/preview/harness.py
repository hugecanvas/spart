# SPart View Type preview harness.
#
# For every case in cases.py and every view button of its View Type dialog:
#   1. run the module's real dialog flow in the interpreter (dlgsim), clicking the view buttons one by one with
#      the button under test clicked last, and keep the image tile "preview" as the LISP drew it (vector_image
#      calls) after that click;
#   2. take the arguments the command passed to its block maker (= the block it would really build), draw that
#      block with the module's DrawByType and render it with an independent renderer (render.py) into the same
#      tile frame;
#   3. compare the two rasters (1 px tolerance, overall and per colour), check that the preview was drawn with
#      exactly the block's arguments, that nothing was left in the drawing (temporary *U block deleted), that the
#      preview drawn when the dialog opens matches the default view, that the block really is the view its label
#      names (markers.py), and that the note line under the preview is set where the dialog has one.
# 'blocked' cases type an invalid length: the preview must be empty and OK must not close the dialog.
# Outputs (in the output folder): report.md, report.json, results.pkl, sheets/<module>-<n>.png (left = preview as
# the dialog shows it, right = the real block in the same frame), live_cases.lsp (the same cases replayed in
# GstarCAD by tools/gcad_previewtest.ps1, which writes live_vecs.txt; add_live() compares it with the run).
#
# usage: harness.py <src dir (UTF-8 lsp/dcl)> <out dir> [--live-build <dir with the CP949 build>] [--round N] [--lazy]
#   --lazy : the GstarCAD replay does not load SPPreview.lsp itself, the modules must find it (findfile or their folder)
import sys, os, json, copy, math, time, re, pickle
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE)); sys.path.insert(0, HERE)
import dlgsim, minilisp as M
import render as R
import markers as K
from cases import MODULES, VIEWKEYS, CASES, REASON_IN_ERROR, MAXLEN, MSG_LONG, MSG_LEN, NOTES, extent
from PIL import Image, ImageDraw, ImageFont

PASS_A = PASS_B = 0.98     # raster cover, both ways
PASS_COLOUR = 0.95         # per colour, both ways
PASS_OPEN = 0.98
FALLBACK_DIR = 'D:\\설계자료\\LISP\\'      # *XXX-FOLDER* of the modules


def same(a, b, tol=1e-9):
    if isinstance(a, (int, float)) and isinstance(b, (int, float)) and not isinstance(a, bool) and not isinstance(b, bool):
        return abs(a - b) <= tol * max(1.0, abs(a), abs(b))
    if isinstance(a, list) and isinstance(b, list):
        return len(a) == len(b) and all(same(x, y, tol) for x, y in zip(a, b))
    if isinstance(a, M.Pair) and isinstance(b, M.Pair): return same(a.a, b.a, tol) and same(a.b, b.b, tol)
    return a == b


def lisp(v):
    if v is None: return 'nil'
    if v is True: return 'T'
    if isinstance(v, M.Sym): return str(v)
    if isinstance(v, int): return str(v)
    if isinstance(v, float): return repr(v)
    if isinstance(v, str): return '"' + v.replace('\\', '\\\\').replace('"', '\\"') + '"'
    if isinstance(v, M.Pair): return f'({lisp(v.a)} . {lisp(v.b)})'
    if isinstance(v, list): return '(' + ' '.join(lisp(x) for x in v) + ')'
    raise TypeError(f'cannot write {v!r} as LISP')


def lisp_value(v): return ("'" + lisp(v)) if isinstance(v, (list, M.Pair)) else lisp(v)


def safe_check(module, args, ents):
    """a marker that raises is a failed marker, not a harness crash"""
    try:
        return K.check(module, args, ents)
    except Exception as ex:
        return [('marker error', False, f'{type(ex).__name__}: {str(ex)[:100]}')]


def vecs_of(snap): return [tuple(v[1:]) for v in snap[2].get('preview', []) if v[0] == 'vec']


def loader_checks(src, files):
    """the module finds SPPreview.lsp by itself: on the support path (findfile) and, failing that, in its own folder"""
    out = []
    first = {}
    for c in CASES:
        if c['kind'] == 'std': first.setdefault(c['module'], c)
    for how in ('support path', 'module folder'):
        for mod, c in first.items():
            lsp, dcl = files[mod]
            keys = VIEWKEYS[c['dialog']]
            script = c['steps'] + [(c['dialog'], 'view', {'edits': c['edits'], 'click': c['pre'] + keys, 'pick': keys[-1]})]

            def setup(I, how=how):
                if how == 'support path': I.files['SPPreview.lsp'] = f'{src}/SPPreview.lsp'
                else: I.files[FALLBACK_DIR + 'SPPreview.lsp'] = f'{src}/SPPreview.lsp'
            try:
                st = dlgsim.run(lsp, dcl, MODULES[mod]['flow'], MODULES[mod]['make'], script, setup)
                n = [len(vecs_of(s)) for s in st['snaps'] if s[0] == c['dialog']]
                out.append(dict(module=mod, how=how, case=c['name'], vectors_per_snapshot=n, ok=bool(n) and min(n) > 0))
            except Exception as ex:
                out.append(dict(module=mod, how=how, case=c['name'], error=str(ex)[:300], ok=False))
    return out


def session_checks(src, files):
    """two commands in one drawing session (SPPreview.lsp loaded once), and a session where SPPreview.lsp was not
    found at the first command (no preview, no error; by design the module does not look again in that session)"""
    out = []
    c = next((x for x in CASES if x['module'] == 'SPPipe' and x['kind'] == 'std'), None)
    if c is None: return out          # (mutate.py runs other modules alone)
    lsp, dcl = files['SPPipe']; spec = MODULES['SPPipe']
    keys = VIEWKEYS[c['dialog']]
    script = lambda: c['steps'] + [(c['dialog'], 'view', {'edits': c['edits'], 'click': keys, 'pick': keys[-1]})]
    I = M.new(); I.run(lsp); I.files['SPPreview.lsp'] = f'{src}/SPPreview.lsp'
    n = []
    for i in range(2):
        st = dlgsim.run(lsp, dcl, spec['flow'], spec['make'], script(), interp=I)
        n.append(min(len(vecs_of(s)) for s in st['snaps'] if s[0] == c['dialog']))
    out.append(dict(check='second command in the same session draws the preview', ok=min(n) > 0, detail=f'smallest preview per command {n}'))
    I = M.new(); I.run(lsp)
    st1 = dlgsim.run(lsp, dcl, spec['flow'], spec['make'], script(), interp=I)
    n1 = max(len(vecs_of(s)) for s in st1['snaps'] if s[0] == c['dialog'])
    I.files['SPPreview.lsp'] = f'{src}/SPPreview.lsp'      # file appears later in the same session
    st2 = dlgsim.run(lsp, dcl, spec['flow'], spec['make'], script(), interp=I)
    n2 = max(len(vecs_of(s)) for s in st2['snaps'] if s[0] == c['dialog'])
    out.append(dict(check='SPPreview.lsp missing: no preview, no error, block still built', ok=n1 == 0 and bool(st1['made']) and not I.g.get('spv:err'),
                    detail=f'vectors {n1}, block {st1["made"][0][0] if st1["made"] else None}'))
    out.append(dict(check='(info) file added later in the same session is not looked for again until a new drawing session', ok=True,
                    detail=f'second command vectors {n2}'))
    return out


def run_all(src):
    pvsrc = open(f'{src}/SPPreview.lsp', encoding='utf-8').read()
    files = {m: (open(f'{src}/{m}.lsp', encoding='utf-8').read(), open(f'{src}/{m}.dcl', encoding='utf-8').read()) for m in MODULES}
    results = []
    loader = loader_checks(src, files)
    session = session_checks(src, files)
    for c in CASES:
        spec = MODULES[c['module']]; lsp, dcl = files[c['module']]
        dl = dlgsim.dialogs(dcl); lab = dlgsim.labels(dcl)
        allkeys = VIEWKEYS[c['dialog']]
        keys = c['views'] or allkeys
        groups = dl[c['dialog']][2]
        group_ok = any(set(g) == set(allkeys) for g in groups)
        tile = dl[c['dialog']][3].get('preview')
        has_note = 'pvnote' in dl[c['dialog']][1]
        case_draw = {}          # view -> (drawargs, block entities) for the marker cross-check
        for pick in keys:
            calls = []
            quiet = []          # set while the oracle redraws, so its SPV:Show call is not taken as the dialog's

            def setup(I, calls=calls, quiet=quiet):
                I.files['SPPreview.lsp'] = f'{src}/SPPreview.lsp'
                I.run(pvsrc)
                orig = I.g['spv:show']

                def show(key, fn, args):
                    if not quiet: calls.append((key, fn, copy.deepcopy(args)))
                    return I.call(orig, [key, fn, args])
                I.g['spv:show'] = show

            def oracle(I, st, call=spec['call'][c['dialog']], quiet=quiet):
                saved = {k: list(v) for k, v in st['images'].items()}
                quiet.append(1)
                try:
                    I.run(call)
                    fresh = list(st['images'].get('preview', []))
                finally:
                    quiet.pop()
                    st['images'].clear(); st['images'].update(saved)
                return fresh
            def probe(I, st, spec=spec, quiet=quiet):
                saved = (st['status'], dict(st['tiles']), I.g.get(spec['tmp']))
                quiet.append(1)
                try:
                    I.g[spec['tmp']] = None; st['status'] = None
                    I.run(st['actions']['accept'])
                    if st['status'] == 1:
                        return ('ok', copy.deepcopy(I.ev(M.read_all(spec['flowargs'])[0], I.dyn)))
                    return ('refused', st['tiles'].get('error', ''))
                except Exception as ex:
                    return ('error', f'{type(ex).__name__}: {str(ex)[:100]}')
                finally:
                    quiet.pop()
                    st['status'], tiles, I.g[spec['tmp']] = saved
                    st['tiles'].clear(); st['tiles'].update(tiles)
            clicks = c['pre'] + [k for k in allkeys if k != pick] + [pick]
            view_arg = {'edits': c['edits'], 'click': clicks, 'pick': pick, 'oracle': oracle, 'probe': probe}
            if c['kind'] == 'blocked': view_arg['expect_blocked'] = True
            script = c['steps'] + [(c['dialog'], 'view', view_arg)]
            rec = dict(module=c['module'], case=c['name'], kind=c['kind'], dialog=c['dialog'], view=pick,
                       label=lab.get((c['dialog'], pick), ''), group_ok=group_ok, tile=tile, reasons=[])
            if not tile:
                rec.update(status='FAIL', reasons=['the dialog has no image tile "preview"']); results.append(rec); continue
            try:
                st = dlgsim.run(lsp, dcl, spec['flow'], spec['make'], script, setup)
            except Exception as ex:
                msg = str(ex)
                rec.update(status='DISABLED' if 'is disabled' in msg else 'ERROR', reasons=[msg[:400]])
                results.append(rec); continue
            I = st['I']
            snaps = [s for s in st['snaps'] if s[0] == c['dialog']]
            open_snap, pick_snap = snaps[0], [s for s in snaps if s[1] == pick][-1]
            buf = pick_snap[2].get('preview', [])
            pv = [tuple(v[1:]) for v in buf if v[0] == 'vec']
            fills = [v for v in buf if v[0] == 'fill']
            note = pick_snap[3].get('pvnote') if has_note else None
            rec.update(list_pick=next((e[4] for e in reversed(st['log']) if e[0] == 'list'), ''), pv=pv, n_pv=len(pv), note=note,
                       spv_err=repr(I.g.get('spv:err')) if I.g.get('spv:err') else None, blocks_left=sorted(I.blockdefs),
                       disabled=sorted({k for d, k in st['disabled'] if d == c['dialog']}))
            r = rec['reasons']
            # every snapshot (open, each edit, each click) must show what the module draws for that state :
            # a missing or wrong action leaves the old picture (round 2 finding 3)
            stale = []
            for s in snaps:
                if s[4] is None: continue
                exp = [tuple(v[1:]) for v in s[4] if v[0] == 'vec']
                if vecs_of(s) != exp: stale.append(f'{s[1]} ({len(vecs_of(s))} shown / {len(exp)} expected)')
            rec['events'] = [s[1] for s in snaps]
            if stale: r.append('preview not refreshed after: ' + ', '.join(stale))
            # every snapshot against what OK would build at that moment (independent of the preview code:
            # round 3 finding 3), plus the reason / note lines the dialog shows (findings 2 and 5)
            wrong, cache = [], {}
            itype = I.g.get(spec['typevar']) if spec['typevar'] else None
            for s in snaps:
                pr = s[5]; shown = vecs_of(s)
                view = next((k for k in allkeys if s[3].get(k) == '1'), None)
                if pr is None: continue
                if pr[0] == 'error': wrong.append(f'{s[1]}: OK raised {pr[1]}'); continue
                too_long = pr[0] == 'ok' and extent(c['module'], pr[1]) > MAXLEN
                if pr[0] == 'refused' or too_long:
                    if shown: wrong.append(f'{s[1]}: preview should be empty ({"OK refused" if pr[0] == "refused" else "over 20 m"}), shows {len(shown)} vectors')
                else:
                    key = lisp(pr[1])
                    if key not in cache:
                        I.ents = []
                        try:
                            I.call(I.g[spec['draw']], copy.deepcopy(pr[1])); cache[key] = R.reference(list(I.ents), *tile)
                        except Exception as ex:
                            cache[key] = None
                    if cache[key] is None: wrong.append(f'{s[1]}: the block OK would build cannot be drawn')
                    else:
                        cm = R.compare(shown, cache[key], *tile)
                        if min(cm['A'], cm['B']) < PASS_A or cm['colour_min'] < PASS_COLOUR:
                            wrong.append(f"{s[1]}: preview differs from the block OK would build now (A {cm['A']:.3f} B {cm['B']:.3f})")
                why = MSG_LEN if pr[0] == 'refused' else MSG_LONG if too_long else ''
                if c['dialog'] in REASON_IN_ERROR and s[3].get('error', '') != why:
                    wrong.append(f"{s[1]}: error line {s[3].get('error', '')!r}, expected {why!r}")
                if c['dialog'] in spec['note']:
                    if c['dialog'] == 'tap_viewtype': want = why
                    elif c['dialog'] == 'pipe_viewtype_ft' and too_long: want = MSG_LONG
                    else: want = NOTES.get((c['module'], itype, view), '')
                    if s[3].get('pvnote', '') != want: wrong.append(f"{s[1]}: note {s[3].get('pvnote', '')!r}, expected {want!r}")
            rec['probe_checked'] = sum(1 for s in snaps if s[5] is not None)
            if wrong: r.append('after events: ' + ' | '.join(wrong[:6]) + (f' (+{len(wrong) - 6})' if len(wrong) > 6 else ''))
            if c['kind'] == 'toolong':
                # length over *SPV-MAXLEN* : no preview drawn (it would take long), OK still builds the block as typed
                rec.update(ref=[], cmp=None)
                if pv: r.append(f'preview should be skipped for this length, has {len(pv)} vectors')
                if not st['made']: r.append('no block was built - OK must still work')
                if rec['blocks_left']: r.append(f"temporary block left {rec['blocks_left']}")
                rec['status'] = 'FAIL' if r else 'PASS'
                results.append(rec); continue
            if c['kind'] == 'blocked':
                # invalid input : empty preview, OK refused, no block
                rec.update(ref=[], cmp=None, blocked=st.get('blocked'))
                if pv: r.append(f'preview should be empty for the invalid input, has {len(pv)} vectors')
                if not st.get('blocked'): r.append('OK closed the dialog')
                if st['made']: r.append(f'a block was built: {st["made"][0][0]}')
                if rec['blocks_left']: r.append(f"temporary block left {rec['blocks_left']}")
                rec['status'] = 'FAIL' if r else 'PASS'
                results.append(rec); continue
            made = st['made'][0]; drawargs = list(made[1:])
            if 'length' in c['edits'] and spec['lidx'] is not None and drawargs[spec['lidx']] is not None:
                typed = I.call(I.g['atof'], [c['edits']['length']])
                if typed > 0 and abs(drawargs[spec['lidx']] - typed) > 1e-9:
                    r.append(f"typed length {c['edits']['length']} is not in the block: L = {drawargs[spec['lidx']]}")
            I.ents = []
            try:
                I.call(I.g[spec['draw']], copy.deepcopy(drawargs))
            except Exception as ex:          # the command itself would fail: a failure, not a harness crash
                rec.update(status='FAIL', ref=[], cmp=None)
                r.append(f'the block itself cannot be drawn: {type(ex).__name__}: {str(ex)[:120]}')
                results.append(rec); continue
            ents = list(I.ents)
            ref = R.reference(ents, *tile)
            cmp = R.compare(pv, ref, *tile)
            last = calls[-1] if calls else None
            args_ok = bool(last) and last[1] == spec['draw'] and same(last[2], drawargs)
            default = next((k for k in allkeys if open_snap[3].get(k) == '1'), None)
            mks = safe_check(c['module'], drawargs, ents)
            rec.update(drawargs=lisp(drawargs), n_ref=len(ref), cmp=cmp, args_ok=args_ok, ref=ref,
                       preview_call=(str(last[1]) if last else None), fills=[list(f[1:]) for f in fills], default_view=default,
                       markers=[list(m) for m in mks])
            if pick == default and not c['edits'] and not c['pre']:
                ob = vecs_of(open_snap)
                oc = R.compare(ob, ref, *tile)
                rec['open_cmp'] = dict(A=oc['A'], B=oc['B'], n=len(ob))
            # live replay : context the preview reads + the dialog tiles at the moment of the snapshot
            rec['live'] = dict(tag=f"{c['module']}|{c['name']}|{pick}", dialog=c['dialog'], call=spec['call'][c['dialog']],
                               ctx={v: I.g.get(v.lower()) for v in spec['ctx']},
                               tiles={k: v for k, v in pick_snap[3].items() if k in dl[c['dialog']][1]
                                      and k not in ('error', 'accept', 'cancel', 'pvnote') and not k.startswith('selname')})
            if not group_ok: r.append(f'view buttons {allkeys} are not one radio group of {c["dialog"]}')
            if not pv: r.append('preview is empty')
            if cmp['A'] < PASS_A: r.append(f"preview lines not in the block: cover A {cmp['A']:.3f}")
            if cmp['B'] < PASS_B: r.append(f"block lines missing in the preview: cover B {cmp['B']:.3f}")
            if cmp['colour_min'] < PASS_COLOUR: r.append(f"colour mismatch {cmp['colours']}")
            if not args_ok: r.append(f'preview drawn with other arguments than the block: {last[1] if last else None} {lisp(last[2]) if last else ""}')
            if rec['spv_err']: r.append(f"draw error in preview {rec['spv_err']}")
            if rec['blocks_left']: r.append(f"temporary block left {rec['blocks_left']}")
            if len(fills) != 1 or tuple(fills[0][1:]) != (0, 0, tile[0], tile[1], 0): r.append(f'background fill {fills}')
            if 'open_cmp' in rec and min(rec['open_cmp']['A'], rec['open_cmp']['B']) < PASS_OPEN:
                r.append(f"preview shown when the dialog opens does not match the default view {default}: {rec['open_cmp']}")
            for name, ok, detail in mks:
                if not ok: r.append(f'marker "{name}" failed: {detail}')
            rec['status'] = 'FAIL' if r else 'PASS'
            results.append(rec)
            case_draw[pick] = (drawargs, ents, ref, rec)
        # marker cross-check (round 2 finding 2): the markers of view v must FAIL on the drawing of every other view u
        # of the same case and on an empty drawing - unless u draws exactly the same picture (pipe Front = Top ...)
        for v, (args_v, ents_v, ref_v, rec_v) in case_draw.items():
            wrong = []
            for u, (args_u, ents_u, ref_u, rec_u) in case_draw.items():
                if u == v: continue
                same_pic = R.compare(ref_v, ref_u, *tile)
                if min(same_pic['A'], same_pic['B']) >= 0.999: continue
                mk = safe_check(c['module'], args_v, ents_u)
                if mk and all(m[1] for m in mk): wrong.append(u)
            mk = safe_check(c['module'], args_v, [])
            if not mk or all(m[1] for m in mk): wrong.append('(empty drawing)')
            rec_v['cross'] = wrong
            if wrong:
                rec_v['reasons'].append(f'markers of {v} also pass on {wrong} - they cannot tell the views apart')
                rec_v['status'] = 'FAIL'
    return results, loader, session


# ---------------------------------------------------------------- outputs
def font(sz):
    for f in ('C:/Windows/Fonts/malgun.ttf', 'C:/Windows/Fonts/arial.ttf'):
        try: return ImageFont.truetype(f, sz)
        except Exception: pass
    return ImageFont.load_default()


def colour_counts(segs, w, h):
    out = {}
    for c in sorted({s[4] for s in segs}): out[c] = R.lit(R.mask(segs, w, h, c))
    return ' '.join(f'c{c}:{n}' for c, n in out.items())


def sheets(results, out, per_page=4):
    os.makedirs(f'{out}/sheets', exist_ok=True)
    f1, f2 = font(15), font(13)
    names = []
    by_mod = {}
    for r in results: by_mod.setdefault(r['module'], {}).setdefault(r['case'], []).append(r)
    for mod, cases in by_mod.items():
        items = list(cases.items())
        for page in range(0, len(items), per_page):
            chunk = items[page:page + per_page]
            ncol = max(len(v) for _, v in chunk)
            W, H = 322, 192
            cw, ch = 2 * W + 18, H + 104
            img = Image.new('RGB', (ncol * cw + 10, len(chunk) * (ch + 30) + 10), (235, 235, 235))
            d = ImageDraw.Draw(img)
            y = 6
            for cname, recs in chunk:
                d.text((8, y), f'{mod}  |  {cname}  |  {recs[0]["dialog"]}  |  {recs[0]["kind"]}  |  list: {recs[0].get("list_pick", "")}', fill=(0, 0, 0), font=f1)
                y += 24
                for i, r in enumerate(recs):
                    x = 6 + i * cw
                    d.text((x, y), 'preview (dialog)', fill=(90, 90, 90), font=f2)
                    d.text((x + W + 6, y), 'block that is built', fill=(90, 90, 90), font=f2)
                    ty = y + 18
                    if 'pv' in r and r['status'] in ('PASS', 'FAIL'):
                        img.paste(R.picture(r['pv'], W, H), (x, ty))
                        if r.get('ref') is not None: img.paste(R.picture(r['ref'], W, H), (x + W + 6, ty))
                    else:
                        d.rectangle([x, ty, x + 2 * W + 6, ty + H], fill=(60, 60, 60))
                        d.text((x + 10, ty + 10), f"{r['status']}: {'; '.join(r['reasons'])[:90]}", fill=(255, 220, 120), font=f2)
                    col = (0, 120, 0) if r['status'] == 'PASS' else (200, 0, 0) if r['status'] in ('FAIL', 'ERROR') else (90, 90, 90)
                    cm = r.get('cmp')
                    yy = ty + H + 4
                    d.text((x, yy), f"[{r['view']}] {r['label']}", fill=(0, 0, 0), font=f2); yy += 17
                    if r.get('note') is not None: d.text((x, yy), f"note: {r['note']}", fill=(0, 0, 160), font=f2); yy += 17
                    st = r['status'] + (f"   A {cm['A']:.3f} / B {cm['B']:.3f}   vectors {r['n_pv']}" if cm else ('   (empty preview, OK refused)' if r['kind'] == 'blocked' else '   (preview skipped, block built)' if r['kind'] == 'toolong' else ''))
                    d.text((x, yy), st, fill=col, font=f2); yy += 17
                    if r.get('pv'): d.text((x, yy), 'pixels ' + colour_counts(r['pv'], W, H), fill=(60, 60, 60), font=f2); yy += 17
                    mk = r.get('markers') or []
                    if mk: d.text((x, yy), 'marker: ' + ('ok ' if all(m[1] for m in mk) else 'FAIL ') + '; '.join(m[0] for m in mk)[:80], fill=col if not all(m[1] for m in mk) else (60, 60, 60), font=f2)
                y += ch + 6
            name = f'{mod}-{page // per_page + 1}.png'
            img.save(f'{out}/sheets/{name}'); names.append(name)
    return names


def write_live(results, out, build, lazy=False, dcl_dir=None, name='live'):
    """<name>_cases.lsp : replays each case's preview in GstarCAD (CP949 file, paths with forward slashes).
    dcl_dir : load the dialogs from another folder (compat : the original DCL files without the preview tiles)"""
    build = build.replace('\\', '/')
    dcl_dir = (dcl_dir or build).replace('\\', '/')
    vec = (out.replace('\\', '/') + f'/{name}_vecs.txt')
    L = [';; generated by tools/preview/harness.py - replay of the preview cases in GstarCAD (tools/gcad_previewtest.ps1)',
         '(setq *SPV-TRIED* nil SPV:Show nil)']
    if not lazy: L.append(f'(load "{build}/SPPreview.lsp")')
    for m in MODULES: L.append(f'(load "{build}/{m}.lsp")')
    L.append(f'(setq PVT:out "{vec}")')
    L.append('(if (findfile PVT:out) (vl-file-delete PVT:out))')
    L.append('(defun PVT:NBlk (/ b n) (setq n 0 b (tblnext "BLOCK" T)) (while b (setq n (1+ n) b (tblnext "BLOCK"))) n)')
    L.append('(defun PVT:Line (s / f) (if (setq f (open PVT:out "a")) (progn (write-line s f) (close f))))')
    L.append('(setq PVT:n0 (PVT:NBlk))')
    for m in MODULES: L.append(f'(setq PVT:{m} (load_dialog "{dcl_dir}/{m}.dcl"))')
    for r in results:
        if 'live' not in r: continue
        lv = r['live']
        sets = ' '.join(f'{k} {lisp_value(v)}' for k, v in lv['ctx'].items())
        tiles = ' '.join(f'(set_tile {lisp(k)} {lisp(v)})' for k, v in lv['tiles'].items())
        L.append(f'(setq {sets})')
        L.append(f'(if (new_dialog {lisp(lv["dialog"])} PVT:{r["module"]}) (progn {tiles} (setq SPV:LastVecs nil SPV:LastSize (list 0 0) SPV:LastTemp nil) '
                 f'(setq PVT:e (vl-catch-all-apply (quote (lambda () {lv["call"]})))) (SPV:SaveVecs PVT:out {lisp(lv["tag"])}) '
                 f'(PVT:Line (strcat "# TEMP " (if SPV:LastTemp SPV:LastTemp "-") " " (cond ((null SPV:LastTemp) "NONE") ((tblobjname "BLOCK" SPV:LastTemp) "LEFT") (T "DELETED")) '
                 f'" " (if (vl-catch-all-error-p PVT:e) "ERROR" "OK") " " (if SPV:Err "SPVERR" "-"))) (term_dialog)))')
    L.append('(PVT:Line (strcat "# END " (itoa PVT:n0) " " (itoa (PVT:NBlk)) " lazy=' + ('1' if lazy else '0') + ' preview-file=" (if SPV:Show "loaded" "MISSING")))')
    for m in MODULES: L.append(f'(unload_dialog PVT:{m})')
    L.append('(princ)')
    with open(f'{out}/{name}_cases.lsp', 'w', encoding='cp949') as fh: fh.write('\n'.join(L) + '\n')


def read_live(path):
    vecs, temps, cur, end = {}, {}, None, None
    for line in open(path, encoding='cp949', errors='replace'):
        line = line.strip()
        if line.startswith('# END'): end = line[6:].split(); continue
        if line.startswith('# TEMP'):
            parts = line.split()
            if cur: temps[cur] = parts[2:]
            continue
        if line.startswith('# '):
            parts = line[2:].rsplit(' ', 3); cur = parts[0]; vecs[cur] = dict(w=int(parts[1]), h=int(parts[2]), n=int(parts[3]), v=[]); continue
        if cur and line: vecs[cur]['v'].append(tuple(int(x) for x in line.split()))
    return vecs, temps, end


def compare_live(results, path):
    vecs, temps, end = read_live(path)
    rows = []
    for r in results:
        if 'live' not in r: continue
        tag = r['live']['tag']; lv = vecs.get(tag)
        if lv is None: rows.append(dict(tag=tag, status='MISSING')); continue
        w, h = r['tile']
        exact = sorted(lv['v']) == sorted(r['pv'])
        cm = R.compare(lv['v'], r['pv'], w, h)
        ok = exact or min(cm['A'], cm['B']) >= 0.99
        tmp = temps.get(tag, ['?', '?', '?'])
        status = 'SAME' if exact else ('CLOSE' if ok else 'DIFF')
        if tmp[1:2] != ['DELETED'] or tmp[2:3] != ['OK']: status = 'TEMP-' + '-'.join(tmp[1:])
        rows.append(dict(tag=tag, status=status, n_live=len(lv['v']), n_sim=len(r['pv']), temp=tmp,
                         detail=f"live {len(lv['v'])} / sim {len(r['pv'])} vectors, cover {cm['A']:.3f}/{cm['B']:.3f}, tile {lv['w']}x{lv['h']}, temp block {' '.join(tmp)}"))
    n = len(rows); same_n = sum(x['status'] == 'SAME' for x in rows); close_n = sum(x['status'] == 'CLOSE' for x in rows)
    deleted = sum(x.get('temp', ['', ''])[1:2] == ['DELETED'] for x in rows)
    blk = f'블록 수: 시작 {end[0]} / 끝 {end[1]}, {" ".join(end[2:])}' if end else '끝 표시(# END) 없음 - 실기 실행이 중간에 멈춤'
    summary = (f'- 실기 {n}건: 벡터 완전히 같음 {same_n}, 1px 안 {close_n}, 다름 {n - same_n - close_n}. '
               f'임시 블록 지운 뒤 (tblobjname "BLOCK" 이름) = nil {deleted}/{n}. {blk}')
    return dict(summary=summary, rows=rows, end=end)


def compat_live(path):
    """new lsp + original DCL without the preview / note tiles : every case must run without an error escaping and
    draw nothing (no tile), the temporary block still deleted"""
    vecs, temps, end = read_live(path)
    bad = [f'{t}: {len(v["v"])} vectors' for t, v in vecs.items() if v['v']]
    err = [f'{t}: {" ".join(x)}' for t, x in temps.items() if x[1:2] != ['DELETED'] or x[2:3] != ['OK']]
    ok = bool(vecs) and not bad and not err and bool(end)
    swallowed = sum(x[3:4] == ['SPVERR'] for x in temps.values())
    summary = (f'- 옛 DCL(미리보기·안내 타일 없음) + 새 lsp 실기 {len(vecs)}건: 오류 {len(err)}, 그림이 그려진 경우 {len(bad)}, '
               f'미리보기 안에서 잡힌 오류(SPV:Err) {swallowed}, '
               f'임시 블록 삭제 {sum(x[1:2] == ["DELETED"] for x in temps.values())}/{len(temps)}. '
               + (f'블록 수 {end[0]} -> {end[1]}' if end else '끝 표시 없음'))
    return dict(summary=summary, ok=ok, bad=bad[:20], err=err[:20])


def report(results, loader, out, sheet_names, live=None, round_no=None, src='', session=None, compat=None):
    runs = [r for r in results if r['status'] in ('PASS', 'FAIL', 'ERROR')]
    fails = [r for r in results if r['status'] in ('FAIL', 'ERROR')]
    dis = [r for r in results if r['status'] == 'DISABLED']
    nmk = sum(len(r.get('markers') or []) for r in results)
    L = [f'# View Type 미리보기 하네스 보고서' + (f' - round {round_no}' if round_no else ''), '',
         f'- 시각 {time.strftime("%Y-%m-%d %H:%M")}, 원본 `{src}`',
         f'- 경우 {len(CASES)}개 (표준 {sum(c["kind"] == "std" for c in CASES)}, 직접입력 {sum(c["kind"] == "custom" for c in CASES)}, '
         f'잘못된 입력 {sum(c["kind"] == "blocked" for c in CASES)}, 20 m 넘는 길이 {sum(c["kind"] == "toolong" for c in CASES)}), 뷰 실행 {len(runs)}회: **통과 {len(runs) - len(fails)} / 실패 {len(fails)}**, '
         f'고를 수 없는 뷰(비활성) {len(dis)}, 모양 표지 {nmk}개',
         f'- 통과 기준: 미리보기 래스터와 실제 블록 래스터가 서로 1px 안에 {PASS_A:.0%} 이상 (A = 미리보기 선이 블록에 있음, B = 블록 선이 미리보기에 있음), '
         f'색별 {PASS_COLOUR:.0%} 이상, 미리보기 인자 = 블록 인자, 작도 오류 없음, 임시 블록 남지 않음, 열 때 그림 = 기본 뷰, '
         f'모양 표지(라벨이 말하는 뷰인지)와 교차 검사 통과, 모든 스냅숏(열 때·입력·옵션·뷰 클릭) = 그 순간 OK 를 누르면 만들어질 블록, 안내 줄·오류 줄 문구가 기대값과 같음, 입력한 길이가 블록에 들어감. 잘못된 길이는 빈 그림 + OK 거부, 20 m 넘는 크기는 빈 그림 + 블록은 입력대로', '']
    L.append('## 실패' if fails else '## 실패 없음')
    for r in fails: L.append(f"- {r['module']} / {r['case']} / {r['dialog']} [{r['view']}] {r['label']}: " + '; '.join(r['reasons']))
    L += ['', '## SPPreview.lsp 찾기 (지원 경로 findfile, 없으면 모듈 보조 폴더)']
    for l in loader: L.append(f"- {l['module']} ({l['how']}, {l['case']}): {'OK' if l['ok'] else 'FAIL'} {l.get('vectors_per_snapshot', l.get('error', ''))}")
    if session:
        L += ['', '## 같은 세션에서 명령을 이어 쓸 때']
        for x in session: L.append(f"- {x['check']}: {'OK' if x['ok'] else 'FAIL'} ({x['detail']})")
    if compat is not None:
        L += ['', '## 옛 DCL 호환 실기 (compat_vecs.txt)', '', compat['summary']] + [f'- {b}' for b in compat['bad'] + compat['err']]
    if live is not None:
        L += ['', '## GstarCAD 실기 대조 (live_vecs.txt)', '', live['summary']]
        for x in live['rows']:
            if x['status'] != 'SAME': L.append(f"- {x['tag']}: {x['status']} {x.get('detail', '')}")
    L += ['', '## 모듈별', '']
    by = {}
    for r in results: by.setdefault(r['module'], []).append(r)
    for mod, rs in by.items():
        L += [f'### {mod}', '', '| 경우 | 대화상자 | 뷰 | 라벨 | 결과 | A | B | 벡터 | 열 때 | 표지 | 안내 |', '|---|---|---|---|---|---|---|---|---|---|---|']
        for r in rs:
            cm = r.get('cmp') or {}
            oc = r.get('open_cmp'); mk = r.get('markers') or []
            L.append(f"| {r['case']} | {r['dialog']} | {r['view']} | {r['label']} | {r['status']} | "
                     f"{cm.get('A', 0):.3f} | {cm.get('B', 0):.3f} | {r.get('n_pv', '')} | "
                     f"{'' if not oc else ('=' if min(oc['A'], oc['B']) >= PASS_OPEN else 'X')} | "
                     f"{'' if not mk else ('ok' if all(m[1] for m in mk) else 'FAIL')} | {r.get('note') or ''} |")
        L.append('')
    L += ['## 그림 시트 (왼쪽 = 대화상자 미리보기, 오른쪽 = 실제로 만들어질 블록, 같은 틀)', ''] + [f'- sheets/{n}' for n in sheet_names]
    open(f'{out}/report.md', 'w', encoding='utf-8').write('\n'.join(L) + '\n')
    slim = [{k: v for k, v in r.items() if k not in ('pv', 'ref')} for r in results]
    json.dump(dict(results=slim, loader=loader, session=session, compat=compat, live=live, round=round_no, src=src), open(f'{out}/report.json', 'w', encoding='utf-8'),
              ensure_ascii=False, indent=1, default=str)


def main(argv):
    src, out = argv[0], argv[1]
    build = argv[argv.index('--live-build') + 1] if '--live-build' in argv else os.path.join(os.path.dirname(HERE), '..', 'build')
    round_no = argv[argv.index('--round') + 1] if '--round' in argv else None
    os.makedirs(out, exist_ok=True)
    t0 = time.time()
    results, loader, session = run_all(src)
    names = sheets(results, out)
    write_live(results, out, os.path.abspath(build), lazy='--lazy' in argv)
    write_live(results, out, os.path.abspath(build), dcl_dir=os.path.join(os.path.dirname(os.path.dirname(HERE)), 'orig'), name='compat')
    live = compare_live(results, f'{out}/live_vecs.txt') if os.path.exists(f'{out}/live_vecs.txt') else None
    compat = compat_live(f'{out}/compat_vecs.txt') if os.path.exists(f'{out}/compat_vecs.txt') else None
    report(results, loader, out, names, live, round_no, os.path.abspath(src), session, compat)
    pickle.dump(dict(results=results, loader=loader, session=session), open(f'{out}/results.pkl', 'wb'))
    fails = [r for r in results if r['status'] in ('FAIL', 'ERROR')]
    print(f'runs {sum(r["status"] in ("PASS", "FAIL", "ERROR") for r in results)}, fail {len(fails)}, disabled {sum(r["status"] == "DISABLED" for r in results)}, '
          f'loader {sum(l["ok"] for l in loader)}/{len(loader)}, session {sum(x["ok"] for x in session)}/{len(session)}, {time.time() - t0:.0f}s -> {out}')
    if not all(x['ok'] for x in session) or not all(l['ok'] for l in loader): return 1
    return 1 if fails else 0


def add_live(out):
    """after tools/gcad_previewtest.ps1 wrote live_vecs.txt : compare and rewrite the report"""
    saved = pickle.load(open(f'{out}/results.pkl', 'rb'))
    meta = json.load(open(f'{out}/report.json', encoding='utf-8'))
    live = compare_live(saved['results'], f'{out}/live_vecs.txt') if os.path.exists(f'{out}/live_vecs.txt') else None
    compat = compat_live(f'{out}/compat_vecs.txt') if os.path.exists(f'{out}/compat_vecs.txt') else None
    names = sorted(os.listdir(f'{out}/sheets'))
    report(saved['results'], saved['loader'], out, names, live, meta.get('round'), meta.get('src', ''), saved['session'], compat)
    for x in (live, compat):
        if x: print(x['summary'])
    return live


if __name__ == '__main__':
    if sys.argv[1] == '--add-live': add_live(sys.argv[2])
    else: sys.exit(main(sys.argv[1:]))
