import re, minilisp as M
# Scripted run of a whole SPart dialog flow (XXX:RunDialogFlow) in the interpreter.
# The DCL functions are stubbed: each start_dialog is answered from a script (pick a radio key, pick a list row
# by the first word of its label, type values into edit boxes), then the dialog's own "accept" action string is
# evaluated, exactly as the OK button would. The module's MakeBlockAndInsert is replaced by a recorder, so the
# result is what the real command would build.
#
# script items: (dialog_name, 'radio', key) | (dialog_name, 'list', first_word) | (dialog_name, 'edit', {key: text})
#             | (dialog_name, 'view', {'edits': {key: text}, 'click': [keys], 'pick': key, 'expect_blocked': bool})
#             | (dialog_name, 'cancel', None)   (presses Cancel : runs the dialog's cancel action)
#   list picks: first word of the row label, or '#n' = n-th row (0-based). The row each list opened with
#   (its default selection) is kept in st['listdefaults'] = [(dialog, list key, index string), ...]
#   'view' types the edits (running each edit box's action), then clicks the radio buttons one by one (each click
#   sets the button's radio group and runs that button's action, as the mouse would) and keeps a snapshot of the
#   image tiles after every click (st['snaps']), then makes sure 'pick' is the selected button and presses OK.
#   Disabled buttons (mode_tile 1) cannot be clicked: they are listed in st['disabled'] instead.
#   'expect_blocked' : OK must NOT close the dialog (invalid input, error tile set); the dialog is then cancelled
#   and st['blocked'] = (dialog, error text).
#   Edits are typed only once the box is enabled (a view button that enables it is clicked first, as a user would).
#   'oracle' : f(I, st) -> image buffer the module draws when asked again right now; kept with every snapshot so a
#   preview that was not refreshed after an event (missing action) shows up as a difference.
#   'probe' : f(I, st) -> what pressing OK right now would build (the harness runs the accept action in a sandbox)
# snapshot = (dialog, event, image tiles, tiles, oracle buffer or None, probe result or None)
#
# Image tiles : dimx_tile / dimy_tile follow GstarCAD 2026 (measured 2026-11-14 : width 46 -> 322 px,
# height 16 -> 192 px, i.e. 7 px per width unit and 12 px per height unit). start_image ... end_image calls
# are kept per tile in st['images'][key] = [('fill', x, y, w, h, c) | ('vec', x1, y1, x2, y2, c), ...].

PX_W, PX_H = 7, 12


def _block_end(s, i):
    depth = 0
    while True:
        if s[i] == '{': depth += 1
        elif s[i] == '}':
            depth -= 1
            if depth == 0: return i
        i += 1


def dialogs(dcl):
    """{dialog: (radio keys, all keys, radio groups, image tiles)}
    all keys also take accept/cancel (ok-cancel rows) and error (errtile); radio groups = [[keys of one
    radio_row / radio_column], ...]; image tiles = {key: (width px, height px)}"""
    out = {}
    for m in re.finditer(r'^(\w+)\s*:\s*dialog\s*\{', dcl, re.M):
        body = dcl[m.end():_block_end(dcl, m.end() - 1)]
        groups = []
        for g in re.finditer(r':\s*(?:boxed_)?radio_(?:row|column)\s*\{', body):
            gb = body[g.end():_block_end(body, g.end() - 1)]
            groups.append(re.findall(r'radio_button\s*\{\s*key\s*=\s*"([^"]+)"', gb))
        images = {}
        for im in re.finditer(r':\s*image\s*\{([^}]*)\}', body):
            attrs = im.group(1)
            k = re.search(r'key\s*=\s*"([^"]+)"', attrs)
            wv = re.search(r'\bwidth\s*=\s*([\d.]+)', attrs); hv = re.search(r'\bheight\s*=\s*([\d.]+)', attrs)
            if k: images[k.group(1)] = (int(round(float(wv.group(1)) * PX_W)) if wv else 0,
                                        int(round(float(hv.group(1)) * PX_H)) if hv else 0)
        out[m.group(1)] = (re.findall(r'radio_button\s*\{\s*key\s*=\s*"([^"]+)"', body),
                           set(re.findall(r'key\s*=\s*"([^"]+)"', body)) | {'accept', 'cancel', 'error'},
                           groups, images)
    return out


def labels(dcl):
    """{(dialog, radio key): label} from the DCL"""
    out = {}
    for m in re.finditer(r'^(\w+)\s*:\s*dialog\s*\{', dcl, re.M):
        body = dcl[m.end():_block_end(dcl, m.end() - 1)]
        for r in re.finditer(r'radio_button\s*\{\s*key\s*=\s*"([^"]+)"\s*;\s*label\s*=\s*"([^"]*)"', body):
            out[(m.group(1), r.group(1))] = r.group(2)
    return out


def run(lsp, dcl, flow, recorder, script, setup=None, interp=None):
    """interp : run in an interpreter that already ran a flow (a second command in the same drawing session)"""
    dl = dialogs(dcl); radio = {k: v[0] for k, v in dl.items()}
    if interp is None:
        I = M.new(); I.run(lsp)
    else:
        I = interp
    if setup: setup(I)
    st = dict(tiles={}, actions={}, lists={}, cur=None, status=None, log=[], made=[], script=list(script), listkey=None,
              used=set(), modes={}, images={}, img=None, snaps=[], disabled=[], I=I, listdefaults=[])

    def use(k): st['used'].add((st['cur'], k)); return k

    def new_dialog(name, dclid, *a):
        st['cur'] = name; st['tiles'] = {}; st['actions'] = {}; st['lists'] = {}; st['modes'] = {}; st['images'] = {}
        return True

    def start_list(key, *a): st['listkey'] = key; st['lists'][key] = []; return key
    def add_list(s): st['lists'][st['listkey']].append(s); return s
    def done_dialog(n=0): st['status'] = n; return n

    def fire(key, value, reason=1):
        """run the action string of a tile the way a click / an edit does"""
        act = st['actions'].get(key)
        if act:
            I.g['$key'] = key; I.g['$value'] = value; I.g['$reason'] = reason
            I.run(act)

    def group_of(name, key):
        for g in dl[name][2]:
            if key in g: return g
        return radio[name]

    def click(name, key):
        for k in group_of(name, key): st['tiles'][k] = '1' if k == key else '0'
        fire(key, '1')

    def start_dialog():
        name = st['cur']
        if not st['script']: raise RuntimeError(f'no scripted answer for dialog {name}')
        want, kind, arg = st['script'].pop(0)
        if want != name: raise RuntimeError(f'expected dialog {want}, got {name}')
        st['status'] = None
        if kind == 'radio':
            for k in group_of(name, arg): st['tiles'][k] = '1' if k == arg else '0'
        elif kind == 'list':
            (key, items), = st['lists'].items()
            if arg.startswith('#'):            # '#n' = n-th row (0-based) when the labels are long
                idx = [int(arg[1:])] if int(arg[1:]) < len(items) else []
            else:
                idx = [i for i, s in enumerate(items) if s.split()[0] == arg]
            if not idx: raise RuntimeError(f'{arg} not in list {[s.split()[0] for s in items]}')
            # the row the dialog opened with (set_tile before start_dialog), before the scripted pick replaces it
            st['listdefaults'].append((name, key, st['tiles'].get(key)))
            st['tiles'][key] = str(idx[0])
            st['log'].append(('list', name, st['tiles'].get('title'), [s.split()[0] for s in items], items[idx[0]]))
        elif kind == 'edit':
            for k, v in arg.items():
                if k not in dl[name][1]: raise RuntimeError(f'{name}: the DCL has no tile {k}')
                st['tiles'][k] = v
        elif kind == 'cancel':
            # the user presses Cancel : the dialog's own cancel action string runs, as the button would
            I.run(st['actions']['cancel'])
            if st['status'] is None: raise RuntimeError(f'{name}: Cancel did not close the dialog')
            return st['status']
        elif kind == 'view':
            oracle = arg.get('oracle'); probe = arg.get('probe')

            def snap(label):
                # (dialog, event, image tiles as drawn, tiles, what the module's preview draws if asked again now,
                #  what OK would build right now - independent of the preview code)
                st['snaps'].append((name, label, {kk: list(vv) for kk, vv in st['images'].items()}, dict(st['tiles']),
                                    oracle(I, st) if oracle else None, probe(I, st) if probe else None))
            snap('(open)')
            edits = dict(arg.get('edits', {}))
            clicks = list(arg.get('click', []))
            if edits:
                # a user can only type into an enabled box : click view buttons (in the scripted order, then the
                # others) until every edited box is enabled, then type, each edit running the box's action
                for k in edits:
                    if k not in dl[name][1]: raise RuntimeError(f'{name}: the DCL has no tile {k}')
                tries = [k for k in clicks if k in radio[name]] + [k for k in radio[name] if k not in clicks]
                for k in [None] + tries:
                    if k is not None:
                        if st['modes'].get(k) == 1: continue
                        click(name, k); snap(k)
                    if all(st['modes'].get(e) != 1 for e in edits): break
                else:
                    raise RuntimeError(f'{name}: the boxes {list(edits)} stay disabled whatever view is chosen')
                for k, v in edits.items():
                    st['tiles'][k] = v; fire(k, v)
                    snap(f'edit {k}={v}')
            for k in clicks:
                if k not in radio[name]: raise RuntimeError(f'{name}: no radio button {k}')
                if st['modes'].get(k) == 1: st['disabled'].append((name, k)); continue
                click(name, k)
                snap(k)
            pick = arg.get('pick')
            if pick:
                if st['modes'].get(pick) == 1: raise RuntimeError(f'{name}: {pick} is disabled')
                if st['tiles'].get(pick) != '1': click(name, pick)
            if arg.get('expect_blocked'):
                # invalid input : OK must leave the dialog open (error tile), then the user cancels
                I.run(st['actions']['accept'])
                if st['status'] is not None: raise RuntimeError(f'{name}: OK closed the dialog although the input is invalid')
                st['blocked'] = (name, st['tiles'].get('error', ''))
                I.run(st['actions']['cancel'])
                return st['status']
        I.run(st['actions']['accept'])
        if st['status'] is None: raise RuntimeError(f'{name}: OK did not close the dialog, error tile = {st["tiles"].get("error")}')
        return st['status']

    # ---- image tiles ----
    def tile_px(k, i):
        im = dl.get(st['cur'], ((), set(), [], {}))[3]
        return im[use(k)][i] if k in im else 0
    def start_image(k):
        if k not in dl.get(st['cur'], ((), set(), [], {}))[3]: raise RuntimeError(f'{st["cur"]}: start_image on {k}, not an image tile')
        st['img'] = (use(k), []); return k
    def fill_image(x, y, w, h, c): st['img'][1].append(('fill', x, y, w, h, c)); return c
    def vector_image(x1, y1, x2, y2, c):
        for v in (x1, y1, x2, y2, c):
            if not isinstance(v, int) or isinstance(v, bool): raise RuntimeError(f'vector_image needs integers, got {v!r}')
        st['img'][1].append(('vec', x1, y1, x2, y2, c)); return c
    def end_image():
        k, buf = st['img']; st['images'][k] = buf; st['img'] = None; return None

    I.g.update({
        'load_dialog': lambda f: 7, 'unload_dialog': lambda i: None, 'new_dialog': new_dialog,
        'set_tile': lambda k, v: st['tiles'].__setitem__(use(k), v) or v, 'get_tile': lambda k: st['tiles'].get(use(k), ''),
        'action_tile': lambda k, a: st['actions'].__setitem__(use(k), a) or True,
        'mode_tile': lambda k, m: st['modes'].__setitem__(use(k), m) and None,
        'start_list': lambda k, *a: start_list(use(k), *a), 'add_list': add_list, 'end_list': lambda: None,
        'start_dialog': start_dialog, 'done_dialog': done_dialog,
        'dimx_tile': lambda k: tile_px(k, 0), 'dimy_tile': lambda k: tile_px(k, 1),
        'start_image': start_image, 'fill_image': fill_image, 'vector_image': vector_image, 'end_image': end_image,
        'alert': lambda s: st['log'].append(('alert', s)),
        recorder: lambda *a: st['made'].append(a),
    })
    try:
        I.call(I.g[flow], ['x.dcl'])
    finally:
        # every tile the LISP reads or writes must exist in that dialog of the DCL (a typo or a missing
        # edit_box would make get_tile return "" -> 0.0 silently in the real program)
        unknown = sorted((d, k) for d, k in st['used'] if d in dl and k not in dl[d][1])
        if unknown: raise RuntimeError(f'tiles used by the LISP but not in the DCL: {unknown}')
    if st['script']: raise RuntimeError(f'unused answers {st["script"]}')
    return st
