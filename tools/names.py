# Block-name collision test: drives each module's real RunDialogFlow with scripted dialog
# answers (getpoint -> nil, so only the block definition is made) and checks that one block
# name never stands for two different shapes.
import sys, itertools, minilisp as M
D = sys.argv[1]

def load(f):
    I = M.new(); I.run(open(f'{D}/{f}.lsp', encoding='utf-8').read())
    I.g['load_dialog'] = lambda f: 1
    I.g['unload_dialog'] = lambda i: None
    I.g['getpoint'] = lambda *a: None
    return I

def run_flow(I, prefix, answers):
    """answers: {fn_name_lower: value or callable(args)->value}"""
    for k, v in answers.items():
        I.g[k] = (v if callable(v) else (lambda *a, _v=v: _v))
    I.ents = []
    I.call(I.g[f'{prefix.lower()}:rundialogflow'], ['x.dcl'])
    blocks = []; cur = None
    for e in I.ents:
        if e.get(0) == 'BLOCK': cur = [e[2], []]
        elif e.get(0) == 'ENDBLK': blocks.append(cur); cur = None
        elif cur is not None: cur[1].append(e)
    return blocks

def sig(ents):
    out = []
    for e in ents:
        items = []
        for k, v in sorted(((str(k), v) for k, v in e.items()), key=lambda x: x[0]):
            if isinstance(v, float): v = round(v, 6)
            elif isinstance(v, list): v = tuple(round(x, 6) if isinstance(x, float) else (tuple(round(y, 6) for y in x) if isinstance(x, list) else x) for x in v)
            items.append((k, v))
        out.append(tuple(items))
    return tuple(sorted(out, key=repr))

results = {}
def record(mod, blocks, case):
    for name, ents in blocks:
        results.setdefault(mod, {}).setdefault(name, {}).setdefault(sig(ents), case)

def choice(mapping):
    # RunChoiceDialog stub keyed by dialog name (2nd arg)
    return lambda dclid, dlg, *rest: mapping[dlg]

# ---- SPGear
I = load('SPGear')
for imode, m, z, b, bore, vt in itertools.product(['S', 'D'], [2.0, 2.5], [20, 30], [10.0, 20.0], [0.0, 15.0], ['F', 'S2']):
    ans = {'ger:runchoicedialog': imode, 'ger:runmodulelistdialog': m,
           'ger:rundimdialog': [m, z, b, bore], 'ger:runviewdialog': vt}
    record('SPGear', run_flow(I, 'GER', ans), (imode, m, z, b, bore, vt))

# ---- SPSprocket
I = load('SPSprocket')
rows = I.g['*spk-chain*'][2:4]
for imode, ri, N, b, bore, vt, pdr in itertools.product(['S', 'D'], [0, 1], [15, 20], [8.0, 10.0], [0.0, 20.0], ['F', 'S2'], [(12.7, 7.92), (15.875, 10.16)]):
    row = rows[ri]
    p, dr = (row[1], row[2]) if imode == 'S' else pdr
    ans = {'spk:runchoicedialog': imode, 'spk:runchainlistdialog': row,
           'spk:rundimdialog': [p, dr, N, b, bore], 'spk:runviewdialog': vt}
    record('SPSprocket', run_flow(I, 'SPK', ans), (imode, row[0], p, dr, N, b, bore, vt))

# ---- SPChain
I = load('SPChain')
rows = I.g['*chn-chain*'][2:4]
for imode, ri, cust, vt, L in itertools.product(['S', 'D'], [0, 1], [(12.7, 7.92, 3.97, 12.0, 7.95, 1.5, 16.5), (15.875, 10.16, 5.09, 15.0, 9.53, 2.0, 20.6),
                                                             (15.875, 10.16, 5.09, 15.0, 10.0, 2.0, 20.6)],   # v1.1: differs only across the chain
                                                ['F', 'S2'], [100.0, 150.0]):
    ans = {'chn:runchoicedialog': imode, 'chn:runchainlistdialog': rows[ri],
           'chn:runcustomdialog': list(cust), 'chn:runviewdialog': [vt, L]}
    record('SPChain', run_flow(I, 'CHN', ans), (imode, rows[ri][0], cust, vt, L))

# ---- SPBearing
I = load('SPBearing')
for ser, imode, cust, vt in itertools.product(['62'], ['S', 'D'], [[20, 47, 14], [20, 47, 18]], ['F', 'S2']):
    ans = {'brg:runchoicedialog': choice({'brg_cat': 'BALL', 'brg_series': ser, 'brg_inputmode': imode}),
           'brg:runlistdialog': lambda *a: I.g['*brg-6200*'][4], 'brg:runcustomdialog': list(cust), 'brg:runviewdialog': vt}
    record('SPBearing', run_flow(I, 'BRG', ans), ('BALL', imode, cust, vt))
for ut, cust, vt in itertools.product(['UCP', 'UCF', 'UCFL'], [[25, 140, 38, 13, 36.5, 34.1], [25, 140, 38, 13, 40.0, 34.1], [25, 150, 38, 13, 36.5, 34.1]], ['F', 'S2', 'T2']):
    if ut == 'UCF': cust = [cust[0], cust[1], cust[1] * 0.7, 14, cust[4] * 0.7, 18]
    if ut == 'UCFL': cust = [cust[0], cust[1], cust[1] * 0.5, 14, cust[1] * 0.75, cust[4] * 0.7]
    ans = {'brg:runchoicedialog': choice({'brg_cat': 'UNIT', 'brg_unittype': ut, 'brg_inputmode': 'D'}),
           'brg:rununitcustomdialog': list(cust), 'brg:runucpviewdialog': vt}
    record('SPBearing', run_flow(I, 'BRG', ans), (ut, 'D', tuple(cust), vt))

# ---- SPTap
I = load('SPTap')
for st, imode, cust, hole, vt in itertools.product(['MC'], ['S', 'D'], [[10, 1.5, 8.5], [10, 1.5, 8.6]],
                                                    [(True, 30.0, 15.0, True, None), (True, 30.0, 15.0, None, None), (True, 30.0, 15.0, True, True), (None, 30.0, 15.0, True, True)], ['S2', 'T2']):
    ans = {'tap:runchoicedialog': choice({'tap_cat': st, 'tap_inputmode': imode}),
           'tap:runlistdialog': lambda *a: I.g['*tap-mc*'][5], 'tap:runcustomdialog': list(cust),
           'tap:runholedialog': list(hole), 'tap:runviewtypedialog': vt}
    record('SPTap', run_flow(I, 'TAP', ans), (imode, cust, hole, vt))

# ---- SPBolt
I = load('SPBolt')
for st, imode, cust, view in itertools.product(['HB', 'HN'], ['S', 'D'], [[10, 1.5, 16, 6.4], [10, 1.5, 17, 6.4]], [('F', 40.0, None), ('F', 40.0, True), ('F', 50.0, None), ('T2', 0.0, None)]):
    ans = {'blt:runchoicedialog': choice({'blt_cat': st, 'blt_inputmode': imode}),
           'blt:runlistdialog': lambda *a: I.g['*blt-hexbolt*'][5], 'blt:runcustomdialog': list(cust),
           'blt:runviewtypedialog': list(view)}
    record('SPBolt', run_flow(I, 'BLT', ans), (st, imode, cust, view))

tot = 0
for mod, names in results.items():
    bad = {n: v for n, v in names.items() if len(v) > 1}
    tot += len(bad)
    print(f'{mod:11s} 블록이름 {len(names):3d}개, 충돌 {len(bad):3d}개')
    for n, v in list(bad.items())[:3]:
        print(f'    {n}: {len(v)}가지 형상  예) ' + ' | '.join(str(c) for c in list(v.values())[:2]))
print('TOTAL collisions', tot)
